*&---------------------------------------------------------------------*
************************************************************************
* System       : SAP
* Modules      : FB
* Program ID   : ZCFBC002
* T_CODE       : ZCFBC002
* Ref. Program : N/A
* Program Desc.: [FB] 은행 입출금 거래내역 조회
* Create Date  : 2025.07.16
* Create User  : CON_TR03
************************************************************************
*                       Change History
* ---------  ----------  -----------  ---------------------------------
* Chg. No    Chg. Date   Chg. User          Change Desc.
* ---------  ----------  -----------  ---------------------------------
*   N/A
************************************************************************
REPORT ZCFBC002 MESSAGE-ID zcfb01.

include ZCFBC002t01.    "Top Include
include ZCFBC002c01.    "Class, methods logic
include ZCFBC002s01.    "Selection Screen
include ZCFBC002o01.    "Process Before Output
include ZCFBC002i01.    "Process After Input
include ZCFBC002a01.    "ALV Logic Routine
include ZCFBC002f01.    "Business Logic Routine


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

  PERFORM check_authority.
  CHECK gv_exit IS INITIAL.

  PERFORM set_trangb.
  CHECK gv_exit IS INITIAL.

  PERFORM get_sub_data.
  PERFORM get_data.

*----------------------------------------------------------------------*
* END-OF-SELECTION                                                     *
*----------------------------------------------------------------------*
END-OF-SELECTION.

  IF gt_disp[] IS NOT INITIAL.
    MESSAGE s004 WITH  |{ lines( gt_disp ) }|. "& 건을 조회하였습니다.
  ELSE.
    MESSAGE s003 DISPLAY LIKE zfb01_e.
    EXIT.
  ENDIF.

*.
  IF p_auto IS INITIAL.
    CALL SCREEN 0100.
  ELSE.
    PERFORM post_auto.
  ENDIF.
