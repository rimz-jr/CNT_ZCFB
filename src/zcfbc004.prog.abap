************************************************************************
* System       : SAP
* Modules      : FB
* Program ID   : zcfbc004
* T_CODE       : zcfbc004
* Ref. Program : N/A
* Program Desc.: [FB] 지급확정 관리
* Create Date  : 2025.05.07
* Create User  : CON_ABAP02(윤여진)
************************************************************************
*                       Change History
* ---------  ----------  -----------  ---------------------------------
* Chg. No    Chg. Date   Chg. User          Change Desc.
* ---------  ----------  -----------  ---------------------------------
*   N/A
* U01        2025.06.18  HRBAK         GW상신 로직 구현 필요
* T01        2025.07.24  손영교        예금주조회 결과 검증 필드 추가 요청
************************************************************************
REPORT zcfbc004 MESSAGE-ID zcfb01.

INCLUDE ZCFBC004T01.         "Top Include
INCLUDE ZCFBC004C01.         "Class, methods logic
INCLUDE ZCFBC004S01.         "Selection Screen
INCLUDE ZCFBC004O01.         "Process Before Output
INCLUDE ZCFBC004I01.         "Process After Input
INCLUDE ZCFBC004A01.         "ALV Logic Routine
INCLUDE ZCFBC004F01.         "Business Logic Routine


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

  PERFORM get_payment_data.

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

  IF NOT sy-batch IS INITIAL. EXIT. ENDIF.
  CALL SCREEN 0100.
