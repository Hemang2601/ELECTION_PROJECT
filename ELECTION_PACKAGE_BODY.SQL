CREATE OR REPLACE PACKAGE BODY Election_Pkg AS

  -- ELECTION
  PROCEDURE add_election(p_name VARCHAR2, p_type VARCHAR2, p_year NUMBER, p_start DATE, p_end DATE, p_status VARCHAR2) IS
  BEGIN
    INSERT INTO ELECTION VALUES (
      election_seq.NEXTVAL, p_name, p_type, p_year, p_start, p_end, p_status, SYSDATE
    );
    DBMS_OUTPUT.PUT_LINE('Election "' || p_name || '" added successfully.');
  END;

  FUNCTION get_election_status(p_id NUMBER) RETURN VARCHAR2 IS
    v_status VARCHAR2(20);
  BEGIN
    SELECT status INTO v_status FROM ELECTION WHERE election_id = p_id;
    RETURN v_status;
  END;

  -- CONSTITUENCY
  PROCEDURE add_constituency(p_name VARCHAR2, p_state VARCHAR2, p_city VARCHAR2) IS
  BEGIN
    INSERT INTO CONSTITUENCY VALUES (
      constituency_seq.NEXTVAL, p_name, p_state, p_city, SYSDATE
    );
    DBMS_OUTPUT.PUT_LINE('Constituency "' || p_name || '" added successfully.');
  END;

  FUNCTION count_constituencies(p_state VARCHAR2) RETURN NUMBER IS
    v_count NUMBER;
  BEGIN
    SELECT COUNT(*) INTO v_count FROM CONSTITUENCY WHERE state_name = p_state;
    RETURN v_count;
  END;

  -- VOTER
  PROCEDURE register_voter(p_name VARCHAR2, p_dob DATE, p_gender CHAR, p_aadhar VARCHAR2, p_address VARCHAR2, p_city VARCHAR2, p_state VARCHAR2, p_pincode VARCHAR2, p_mobile VARCHAR2, p_constituency NUMBER) IS
  BEGIN
    INSERT INTO VOTER VALUES (
      voter_seq.NEXTVAL, p_name, p_dob, p_gender, p_aadhar, p_address, p_city, p_state, p_pincode, p_mobile, p_constituency, 'N', SYSDATE
    );
    DBMS_OUTPUT.PUT_LINE('Voter "' || p_name || '" registered successfully.');
  END;

  FUNCTION has_voted(p_voter_id NUMBER) RETURN CHAR IS
    v_status CHAR(1);
  BEGIN
    SELECT has_voted INTO v_status FROM VOTER WHERE voter_id = p_voter_id;
    RETURN v_status;
  END;

  -- PARTY
  PROCEDURE add_party(p_name VARCHAR2, p_leader VARCHAR2, p_year NUMBER, p_hq VARCHAR2, p_contact VARCHAR2) IS
  BEGIN
    INSERT INTO PARTY VALUES (
      party_seq.NEXTVAL, p_name, p_leader, p_year, p_hq, p_contact, SYSDATE
    );
    DBMS_OUTPUT.PUT_LINE('Party "' || p_name || '" added successfully.');
  END;

  -- CANDIDATE
  PROCEDURE add_candidate(p_name VARCHAR2, p_party_id NUMBER, p_election_id NUMBER, p_constituency_id NUMBER, p_age NUMBER, p_gender CHAR, p_contact VARCHAR2) IS
    v_cid NUMBER;
  BEGIN
    SELECT candidate_seq.NEXTVAL INTO v_cid FROM dual;

    INSERT INTO CANDIDATE VALUES (
      v_cid, p_name, p_party_id, p_election_id, p_constituency_id, p_age, p_gender, p_contact, SYSDATE
    );

    INSERT INTO RESULT VALUES (
      result_seq.NEXTVAL, p_election_id, p_constituency_id, v_cid, 0, NULL, SYSDATE
    );
    DBMS_OUTPUT.PUT_LINE('Candidate "' || p_name || '" added successfully with initial result entry.');
  END;

  FUNCTION count_candidates(p_election_id NUMBER) RETURN NUMBER IS
    v_count NUMBER;
  BEGIN
    SELECT COUNT(*) INTO v_count FROM CANDIDATE WHERE election_id = p_election_id;
    RETURN v_count;
  END;

 PROCEDURE cast_vote(p_voter_id NUMBER, p_choice NUMBER) IS
  v_constituency_id NUMBER;
  v_election_id NUMBER;
  v_candidate_id NUMBER;
  i NUMBER := 1;

  CURSOR c_candidates IS
    SELECT candidate_id
    FROM CANDIDATE
    WHERE constituency_id = v_constituency_id
      AND election_id = v_election_id;
BEGIN
  -- Get voter's constituency
  SELECT constituency_id INTO v_constituency_id
  FROM VOTER WHERE voter_id = p_voter_id;

  -- Get current election
  SELECT election_id INTO v_election_id
  FROM ELECTION
  WHERE status = 'Ongoing'
    AND EXISTS (
      SELECT 1 FROM CANDIDATE
      WHERE election_id = ELECTION.election_id
        AND constituency_id = v_constituency_id
    )
    AND ROWNUM = 1;

  -- Map choice number to candidate_id
  FOR c IN c_candidates LOOP
    IF i = p_choice THEN
      v_candidate_id := c.candidate_id;
      EXIT;
    END IF;
    i := i + 1;
  END LOOP;

  IF v_candidate_id IS NULL THEN
    RAISE_APPLICATION_ERROR(-20101, 'Invalid candidate choice.');
  END IF;

  -- Insert vote
  INSERT INTO VOTE VALUES (
    vote_seq.NEXTVAL, p_voter_id, v_candidate_id, v_election_id, v_constituency_id, SYSDATE
  );

  -- Mark voter as voted
  UPDATE VOTER SET has_voted = 'Y' WHERE voter_id = p_voter_id;

  -- Update result table
  UPDATE RESULT
  SET total_votes = total_votes + 1
  WHERE election_id = v_election_id
    AND constituency_id = v_constituency_id
    AND candidate_id = v_candidate_id;

  DBMS_OUTPUT.PUT_LINE('Vote successfully recorded');
END;


  FUNCTION vote_count(p_candidate_id NUMBER) RETURN NUMBER IS
    v_count NUMBER;
  BEGIN
    SELECT COUNT(*) INTO v_count FROM VOTE WHERE candidate_id = p_candidate_id;
    RETURN v_count;
  END;

  PROCEDURE show_election_result(p_election_id NUMBER) IS
BEGIN
  DBMS_OUTPUT.PUT_LINE(CHR(10) || 'Final Results for Election ID: ' || p_election_id);
  DBMS_OUTPUT.PUT_LINE('-------------------------------------------------------------');
  DBMS_OUTPUT.PUT_LINE('Candidate Name | Party Name | Constituency | Total Votes | Status');
  DBMS_OUTPUT.PUT_LINE('-------------------------------------------------------------');

  FOR r IN (
    SELECT 
      c.candidate_name,
      p.party_name,
      c.constituency_id,
      NVL(res.total_votes, 0) AS total_votes,
      NVL(res.result_status, 'Pending') AS result_status
    FROM candidate c
    LEFT JOIN party p 
           ON c.party_id = p.party_id         -- Correct: fetch party_name using party_id
    LEFT JOIN result res 
           ON c.candidate_id = res.candidate_id
    WHERE c.election_id = p_election_id        -- Correct election filter
    ORDER BY c.constituency_id, res.total_votes DESC
  ) LOOP

    DBMS_OUTPUT.PUT_LINE(
      RPAD(r.candidate_name, 15) || ' | ' ||
      RPAD(r.party_name, 12)      || ' | ' ||
      RPAD(r.constituency_id, 12) || ' | ' ||
      RPAD(r.total_votes, 11)     || ' | ' ||
      r.result_status
    );

  END LOOP;
END show_election_result;



 PROCEDURE generate_result(p_election_id NUMBER) IS
  CURSOR c_const IS
    SELECT DISTINCT constituency_id FROM CANDIDATE WHERE election_id = p_election_id;

  v_max_votes NUMBER;
  v_tie_count NUMBER;
BEGIN
  -- Step 1: Insert missing result rows
  INSERT INTO RESULT (
    result_id, candidate_id, election_id, constituency_id, total_votes, result_status, created_at
  )
  SELECT
    result_seq.NEXTVAL, c.candidate_id, c.election_id, c.constituency_id, 0, NULL, SYSDATE
  FROM CANDIDATE c
  WHERE c.election_id = p_election_id
    AND NOT EXISTS (
      SELECT 1 FROM RESULT r
      WHERE r.candidate_id = c.candidate_id
        AND r.election_id = c.election_id
        AND r.constituency_id = c.constituency_id
    );

  -- Step 2: Update total_votes
  UPDATE RESULT r
  SET r.total_votes = (
    SELECT COUNT(*) FROM VOTE v
    WHERE v.candidate_id = r.candidate_id
      AND v.election_id = r.election_id
      AND v.constituency_id = r.constituency_id
  )
  WHERE r.election_id = p_election_id;

  -- Step 3: Determine winners/ties
  FOR c IN c_const LOOP
    SELECT MAX(total_votes) INTO v_max_votes
    FROM RESULT
    WHERE election_id = p_election_id AND constituency_id = c.constituency_id;

    SELECT COUNT(*) INTO v_tie_count
    FROM RESULT
    WHERE election_id = p_election_id AND constituency_id = c.constituency_id AND total_votes = v_max_votes;

    UPDATE RESULT
    SET result_status = 'Loser'
    WHERE election_id = p_election_id AND constituency_id = c.constituency_id;

    IF v_tie_count = 1 THEN
      UPDATE RESULT
      SET result_status = 'Winner'
      WHERE election_id = p_election_id AND constituency_id = c.constituency_id AND total_votes = v_max_votes;
    ELSE
      UPDATE RESULT
      SET result_status = 'Tie'
      WHERE election_id = p_election_id AND constituency_id = c.constituency_id AND total_votes = v_max_votes;
    END IF;
  END LOOP;

  -- Step 4: Finalize election
  UPDATE ELECTION SET status = 'Completed' WHERE election_id = p_election_id;
  UPDATE VOTER SET has_voted = 'N';
  DBMS_OUTPUT.PUT_LINE('Election result generated and finalized for Election ID: ' || p_election_id);
END;


END Election_Pkg;
/
