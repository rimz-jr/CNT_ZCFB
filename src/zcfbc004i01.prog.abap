*&---------------------------------------------------------------------*
*& Include          ZFBC1110I01
*&---------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*&      Module  EXIT_COMMAND  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE exit_command INPUT.

  CASE gv_okcode.
    WHEN 'BACK' OR 'CANC'.  LEAVE TO SCREEN 0.
    WHEN 'EXIT'.            LEAVE PROGRAM.
  ENDCASE.
  CLEAR gv_okcode.

ENDMODULE.
*&---------------------------------------------------------------------*
*&      Module  USER_COMMAND_0100  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE user_command_0100 INPUT.

  CASE gv_okcode.
    WHEN 'SAVE'.
*      PERFORM save_process.
  ENDCASE.
  CLEAR gv_okcode.

ENDMODULE.
*&---------------------------------------------------------------------*
*&      Module  USER_COMMAND_0200  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE user_command_0200 INPUT.

  CASE gv_okcode.
    WHEN 'OK'.     "확인
*      PERFORM change_document.
      LEAVE TO SCREEN 0.

    WHEN 'CANC'.   "닫기
      CLEAR : gs_chc.
      LEAVE TO SCREEN 0.

  ENDCASE.
  CLEAR gv_okcode.

ENDMODULE.
*&---------------------------------------------------------------------*
*&      Module  SEARCH_HELP_BVTYP  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE search_help_bvtyp INPUT.

* 파트너은행유형의 경우, 선택된 공급업체에 대한 탐색도움말
  DATA lt_return TYPE TABLE OF ddshretval WITH HEADER LINE.
*  DATA l

**  SELECT bvtyp
**    FROM lfbk
**   WHERE lifnr = @gv_lifnr
**   ORDER BY bvtyp
**    INTO TABLE @DATA(lt_lfbk).

*. lfbk 1차 추출
  SELECT bvtyp,
         banks,
         bankl,
         bankn,
         bkref,
         koinh
    FROM lfbk
   WHERE lifnr = @gv_lifnr
   ORDER BY bvtyp
    INTO TABLE @DATA(lt_lfbk).

*. 계좌번호 가공 처리
  CLEAR: gt_bvtyp[].
  LOOP AT lt_lfbk INTO DATA(ls_lfbk).
    MOVE-CORRESPONDING ls_lfbk TO gs_bvtyp.

    "[EnDB] 계좌번호 복호화
*    CALL FUNCTION 'CONVERSION_EXIT_ZNE02_OUTPUT'
*      EXPORTING
*        input  = ls_lfbk-bankn
*      IMPORTING
*        output = ls_lfbk-bankn.

    gs_bvtyp-zfb_bankn = ls_lfbk-bankn.

    "계좌번호 18자리인 경우, 지급참조에 지불계좌 추가 자리수 지정여부 처리
    IF strlen( gs_bvtyp-zfb_bankn ) = 18 AND ls_lfbk-bkref IS NOT INITIAL.
      DATA(lv_bkref) = ls_lfbk-bkref.
      DO 20 TIMES.
        DATA lv_in.
        DATA l_htype  LIKE  dd01v-datatype.

        lv_in = lv_bkref(1).
        CALL FUNCTION 'NUMERIC_CHECK'
          EXPORTING
            string_in = lv_in
          IMPORTING
            htype     = l_htype.
        IF l_htype <> 'NUMC'.
          EXIT.
        ELSE.
          gs_bvtyp-zfb_bankn = gs_bvtyp-zfb_bankn && lv_in.
        ENDIF.
        SHIFT lv_bkref.
      ENDDO.
      CLEAR lv_bkref.
    ENDIF.

    APPEND gs_bvtyp TO gt_bvtyp.
  ENDLOOP.

*.
  CALL FUNCTION 'F4IF_INT_TABLE_VALUE_REQUEST'
    EXPORTING
      retfield        = 'BVTYP'
      dynpprog        = sy-cprog
      dynpnr          = sy-dynnr
*     DYNPROFIELD     = 'GV_SQPNO'
      value_org       = 'S'
    TABLES
*      value_tab       = lt_lfbk
      value_tab       = gt_bvtyp
      return_tab      = lt_return
    EXCEPTIONS
      parameter_error = 1
      no_values_found = 2
      OTHERS          = 3.

  IF sy-subrc = 0.
    READ TABLE lt_return INDEX 1.
    gs_chc-bvtyp = lt_return-fieldval.
  ENDIF.

ENDMODULE.
*&---------------------------------------------------------------------*
*&      Module  GET_TEXT  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE get_text INPUT.

  SELECT SINGLE text1
    INTO gs_chc-text1
    FROM t052u
   WHERE spras = sy-langu
     AND zterm = gs_chc-zterm.

ENDMODULE.
*&---------------------------------------------------------------------*
*&      Module  SEARCH_HELP_ZTERM  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE search_help_zterm INPUT.

*
  SELECT a~zterm, a~text1
    FROM t052u AS a INNER JOIN t052 AS b
                            ON a~zterm = b~zterm
                           AND a~ztagg = b~ztagg
   WHERE a~spras = @sy-langu
     AND b~koart = 'K'
   ORDER BY a~zterm
    INTO TABLE @DATA(lt_t052u).

*
  CALL FUNCTION 'F4IF_INT_TABLE_VALUE_REQUEST'
    EXPORTING
      retfield        = 'ZTERM'
      dynpprog        = sy-cprog
      dynpnr          = sy-dynnr
*     DYNPROFIELD     = 'GV_SQPNO'
      value_org       = 'S'
    TABLES
      value_tab       = lt_t052u
      return_tab      = lt_return
    EXCEPTIONS
      parameter_error = 1
      no_values_found = 2
      OTHERS          = 3.

  IF sy-subrc = 0.
    READ TABLE lt_return INDEX 1.
    gs_chc-zterm = lt_return-fieldval.
  ENDIF.

ENDMODULE.
