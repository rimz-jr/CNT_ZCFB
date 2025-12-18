************************************************************************
* System       : SAP
* Modules      : FB
* Program ID   : ZFBC2020
* T_CODE       : ZFBC2020
* Ref. Program : N/A
* Program Desc.: [FB] 펌뱅킹 해외송금 지급 관리
* Create Date  : 2025.06.26
* Create User  : CON_TR03
************************************************************************
*                       Change History
* ---------  ----------  -----------  ---------------------------------
* Chg. No    Chg. Date   Chg. User          Change Desc.
* ---------  ----------  -----------  ---------------------------------
*   N/A
************************************************************************
REPORT zcfbc006 MESSAGE-ID zCfb01.

INCLUDE ZCFBC006T01.
INCLUDE ZCFBC006C01.
INCLUDE ZCFBC006S01.
INCLUDE ZCFBC006O01.
INCLUDE ZCFBC006I01.
INCLUDE ZCFBC006A01.
INCLUDE ZCFBC006F01.



" -----------------------------------------------------------------------
" INITIALIZATION
" -----------------------------------------------------------------------

INITIALIZATION.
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

  CHECK gv_exit IS INITIAL.
  CALL SCREEN 0100.
