************************************************************************
* System       : SAP
* Modules      : FB
* Program ID   : ZCFBC001
* T_CODE       : ZCFBC001
* Ref. Program : N/A
* Program Desc.: [FB] 은행계좌 정보 관리
* Create Date  : 2025.04.10
* Create User  : CON_ABAP02(윤여진)
************************************************************************
*                       Change History
* ---------  ----------  -----------  ---------------------------------
* Chg. No    Chg. Date   Chg. User          Change Desc.
* ---------  ----------  -----------  ---------------------------------
*   N/A
************************************************************************
REPORT ZCFBC001 MESSAGE-ID ZCFB01.

include ZCFBC001t01.    "Top Include
include ZCFBC001c01.    "Class, methods logic
include ZCFBC001s01.    "Selection Screen
include ZCFBC001o01.    "Process Before Output
include ZCFBC001i01.    "Process After Input
include ZCFBC001a01.    "ALV Logic Routine
include ZCFBC001f01.    "Business Logic Routine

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

  CHECK gv_exit IS INITIAL.
  PERFORM check_authority.

  CHECK gv_exit IS INITIAL.
  PERFORM get_data.

  CALL SCREEN 0100.
