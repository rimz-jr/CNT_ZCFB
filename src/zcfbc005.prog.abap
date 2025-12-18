************************************************************************
* System       : SAP
* Modules      : FB
* Program ID   : zcfbc005
* T_CODE       : zcfbc005
* Ref. Program : N/A
* Program Desc.: [FB] 펌뱅킹 원화이체 지급 관리
* Create Date  : 2025.05.13
* Create User  : CON_ABAP02(윤여진)
************************************************************************
* ※ 지급방법 IMG 추가 시, Guide
* 1. Initialization 구문 so_zlsch 에 추가된 지급방법 추가
* 2. Initialization 구문 개별지급/합산지급 조건에따라 레인지 설정 추가
************************************************************************
*                       Change History
* ---------  ----------  -----------  ---------------------------------
* Chg. No    Chg. Date   Chg. User          Change Desc.
* ---------  ----------  -----------  ---------------------------------
*   N/A
************************************************************************
REPORT zcfbc005 MESSAGE-ID zcfb01.

INCLUDE ZCFBC005T01.             " Top Include
INCLUDE ZCFBC005C01.             " Class, methods logic
INCLUDE ZCFBC005S01.             " Selection Screen
INCLUDE ZCFBC005O01.             " Process Before Output
INCLUDE ZCFBC005I01.             " Process After Input
INCLUDE ZCFBC005A01.             " ALV Logic Routine
INCLUDE ZCFBC005F01.             " Business Logic Routine

" -----------------------------------------------------------------------
" INITIALIZATION
" -----------------------------------------------------------------------

INITIALIZATION.
*-- 지급방법 Setting --*
  PERFORM initialization.

*----------------------------------------------------------------------*
* START-OF-SELECTION                                                   *
*----------------------------------------------------------------------*
START-OF-SELECTION.

  PERFORM create_obj.
  PERFORM check_authority.
  CHECK gv_exit IS INITIAL.

*.
  PERFORM get_bank_master.

  CASE zfb01_x.
    WHEN rb_tra.  "이체대상 전송
      PERFORM get_rb_tra.

    WHEN rb_dis.  "이력조회
      PERFORM get_rb_dis.

    WHEN OTHERS.
  ENDCASE.

*----------------------------------------------------------------------*
* END-OF-SELECTION                                                     *
*----------------------------------------------------------------------*
END-OF-SELECTION.
  IF NOT sy-batch IS INITIAL. EXIT. ENDIF.
  IF p_auto = abap_true. EXIT. ENDIF.

  CALL SCREEN 0100.
