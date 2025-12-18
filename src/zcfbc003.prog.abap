************************************************************************
* System       : SAP
* Modules      : FB
* Program ID   : ZCFBC003
* T_CODE       : ZCFBC003
* Ref. Program : N/A
* Program Desc.: [FB] 환율정보 조회
*SAP에 등록된 매매기준율 환율정보와 K-accounting 펌뱅킹에서
*수신한 환율정보를 조인하여 기간 별, 통화 별 환율정보 조회
* Create Date  : 2025.03.28
* Create User  : CON_ABAP02(윤여진)
************************************************************************
*                       Change History
* ---------  ----------  -----------  ---------------------------------
* Chg. No    Chg. Date   Chg. User          Change Desc.
* ---------  ----------  -----------  ---------------------------------
*   N/A
************************************************************************
REPORT ZCFBC003 MESSAGE-ID ZCFB01.

include ZCFBC003t01.    "Top Include
include ZCFBC003c01.    "Class, methods logic
include ZCFBC003s01.    "Selection Screen
include ZCFBC003o01.    "Process Before Output
include ZCFBC003i01.    "Process After Input
include ZCFBC003a01.    "ALV Logic Routine
include ZCFBC003f01.    "Business Logic Routine

*----------------------------------------------------------------------*
* INITIALIZATION
*----------------------------------------------------------------------*
INITIALIZATION.
  PERFORM initialization.

*----------------------------------------------------------------------*
* START-OF-SELECTION                                                   *
*----------------------------------------------------------------------*
START-OF-SELECTION.

  PERFORM create_obj.

*  PERFORM check_authority.

  PERFORM get_data.

*  PERFORM processing_data.

*  IF NOT sy-batch IS INITIAL. EXIT. ENDIF.
  CALL SCREEN 0100.

*----------------------------------------------------------------------*
* END-OF-SELECTION                                                     *
*----------------------------------------------------------------------*
*END-OF-SELECTION.




*Selection texts
*----------------------------------------------------------
* PA_KURST D       .
* PA_TCURR D       .
* SO_DATUM         조회일자
* SO_FCURR D       .
