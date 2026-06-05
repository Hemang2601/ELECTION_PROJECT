SET SERVEROUTPUT ON;
SET VERIFY OFF;

ACCEPT VOTER_ID PROMPT 'Enter your Voter ID: '

DECLARE
  v_constituency_id NUMBER;
  v_election_id NUMBER;
  i NUMBER := 1;
BEGIN
  SELECT constituency_id INTO v_constituency_id
  FROM voter
  WHERE voter_id = &VOTER_ID;

  SELECT election_id INTO v_election_id
  FROM election
  WHERE status = 'Ongoing'
    AND EXISTS (
      SELECT 1 FROM candidate
      WHERE election_id = election.election_id
        AND constituency_id = v_constituency_id
    )
    AND ROWNUM = 1;

  DBMS_OUTPUT.PUT_LINE(CHR(20) || 'Select your candidate:');

  FOR c IN (
    SELECT c.candidate_name,
           p.party_name              -- FIXED
    FROM candidate c
    JOIN party p ON c.party_id = p.party_id   -- FIXED
    WHERE c.constituency_id = v_constituency_id
      AND c.election_id = v_election_id
  )
  LOOP
    DBMS_OUTPUT.PUT_LINE(i || '. ' || c.candidate_name || ' (' || c.party_name || ')');
    i := i + 1;
  END LOOP;
END;
/


ACCEPT CHOICE PROMPT 'Enter your candidate choice number: '


EXEC Election_Pkg.cast_vote(&VOTER_ID, &CHOICE);
