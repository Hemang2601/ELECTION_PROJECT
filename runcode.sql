CREATE OR REPLACE PACKAGE BODY Election_Pkg AS

  -- ELECTION
  PROCEDURE add_election(p_name VARCHAR2, p_type VARCHAR2, p_year NUMBER, p_start DATE, p_end DATE, p_status VARCHAR2) IS
  BEGIN
    INSERT INTO ELECTION VALUES (
      election_seq.NEXTVAL, p_name, p_type, p_year, p_start, p_end, p_status, SYSDATE
    );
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
  END;

  -- CANDIDATE
  PROCEDURE add_candidate(p_name VARCHAR2, p_party VARCHAR2, p_election_id NUMBER, p_constituency_id NUMBER, p_age NUMBER, p_gender CHAR, p_contact VARCHAR2) IS
    v_cid NUMBER;
  BEGIN
    SELECT candidate_seq.NEXTVAL INTO v_cid FROM dual;

    INSERT INTO CANDIDATE VALUES (
      v_cid, p_name, p_party, p_election_id, p_constituency_id, p_age, p_gender, p_contact, SYSDATE
    );

    INSERT INTO RESULT VALUES (
      result_seq.NEXTVAL, p_election_id, p_constituency_id, v_cid, 0, NULL, SYSDATE
    );
  END;

  FUNCTION count_candidates(p_election_id NUMBER) RETURN NUMBER IS
    v_count NUMBER;
  BEGIN
    SELECT COUNT(*) INTO v_count FROM CANDIDATE WHERE election_id = p_election_id;
    RETURN v_count;
  END;

  -- VOTE
  PROCEDURE cast_vote(p_voter_id NUMBER) IS
    v_constituency_id NUMBER;
    v_election_id NUMBER;
    v_candidate_id NUMBER;
    v_choice NUMBER := 1; -- Simulated choice
    i NUMBER := 1;

    CURSOR c_candidates IS
      SELECT candidate_id, candidate_name, party_name
      FROM CANDIDATE
      WHERE constituency_id = v_constituency_id
        AND election_id = v_election_id;
  BEGIN
    SELECT constituency_id INTO v_constituency_id
    FROM VOTER WHERE voter_id = p_voter_id;

    SELECT election_id INTO v_election_id
    FROM ELECTION
    WHERE status = 'Ongoing'
      AND EXISTS (
        SELECT 1 FROM CANDIDATE
        WHERE election_id = ELECTION.election_id
          AND constituency_id = v_constituency_id
      )
      AND ROWNUM = 1;

    DBMS_OUTPUT.PUT_LINE('Select your candidate:');
    FOR c IN c_candidates LOOP
      DBMS_OUTPUT.PUT_LINE(i || '. ' || c.candidate_name || ' (' || c.party_name || ')');
      IF i = v_choice THEN
        v_candidate_id := c.candidate_id;
      END IF;
      i := i + 1;
    END LOOP;

    INSERT INTO VOTE VALUES (
      vote_seq.NEXTVAL, p_voter_id, v_candidate_id, v_election_id, v_constituency_id, SYSDATE
    );

    UPDATE VOTER SET has_voted = 'Y' WHERE voter_id = p_voter_id;

    UPDATE RESULT
    SET total_votes = total_votes + 1
    WHERE election_id = v_election_id AND constituency_id = v_constituency_id AND candidate_id = v_candidate_id;
  END;

  FUNCTION vote_count(p_candidate_id NUMBER) RETURN NUMBER IS
    v_count NUMBER;
  BEGIN
    SELECT COUNT(*) INTO v_count FROM VOTE WHERE candidate_id = p_candidate_id;
    RETURN v_count;
  END;

  -- RESULT FINALIZATION
  FUNCTION get_winner(p_constituency_id NUMBER) RETURN VARCHAR2 IS
    v_name VARCHAR2(100);
  BEGIN
    SELECT c.candidate_name INTO v_name
    FROM RESULT r JOIN CANDIDATE c ON r.candidate_id = c.candidate_id
    WHERE r.constituency_id = p_constituency_id AND r.result_status = 'Winner';
    RETURN v_name;
  END;

  PROCEDURE generate_result(p_election_id NUMBER) IS
    CURSOR c_const IS
      SELECT DISTINCT constituency_id FROM RESULT WHERE election_id = p_election_id;
    v_max_votes NUMBER;
    v_tie_count NUMBER;
  BEGIN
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

    UPDATE ELECTION SET status = 'Completed' WHERE election_id = p_election_id;
    UPDATE VOTER SET has_voted = 'N';
  END;

END Election_Pkg;
/
