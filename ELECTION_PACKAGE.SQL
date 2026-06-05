CREATE OR REPLACE PACKAGE Election_Pkg AS

  -- ELECTION
  PROCEDURE add_election(p_name VARCHAR2, p_type VARCHAR2, p_year NUMBER, p_start DATE, p_end DATE, p_status VARCHAR2);
  FUNCTION get_election_status(p_id NUMBER) RETURN VARCHAR2;

  -- CONSTITUENCY
  PROCEDURE add_constituency(p_name VARCHAR2, p_state VARCHAR2, p_city VARCHAR2);
  FUNCTION count_constituencies(p_state VARCHAR2) RETURN NUMBER;

  -- VOTER
  PROCEDURE register_voter(p_name VARCHAR2, p_dob DATE, p_gender CHAR, p_aadhar VARCHAR2, p_address VARCHAR2, p_city VARCHAR2, p_state VARCHAR2, p_pincode VARCHAR2, p_mobile VARCHAR2, p_constituency NUMBER);
  FUNCTION has_voted(p_voter_id NUMBER) RETURN CHAR;

  -- CANDIDATE
  PROCEDURE add_candidate(p_name VARCHAR2, p_party_id NUMBER, p_election_id NUMBER, p_constituency_id NUMBER, p_age NUMBER, p_gender CHAR, p_contact VARCHAR2);
  FUNCTION count_candidates(p_election_id NUMBER) RETURN NUMBER;

  -- PARTY
  PROCEDURE add_party(p_name VARCHAR2, p_leader VARCHAR2, p_year NUMBER, p_hq VARCHAR2, p_contact VARCHAR2);

  -- VOTE
  ---@ D:\MARWADI_MCA\ELECTION_PROJECT\cast_vote_flow.sql
  PROCEDURE cast_vote(p_voter_id NUMBER, p_choice NUMBER); 
  FUNCTION vote_count(p_candidate_id NUMBER) RETURN NUMBER;

  -- RESULT
  PROCEDURE show_election_result(p_election_id NUMBER);
  PROCEDURE generate_result(p_election_id NUMBER);

END Election_Pkg;
/
---@ D:\MARWADI_MCA\ELECTION_PROJECT\cast_vote_flow.sql