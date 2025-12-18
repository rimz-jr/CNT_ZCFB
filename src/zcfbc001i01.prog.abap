*&---------------------------------------------------------------------*
*& Include          ZCFBC001I01
*&---------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*&      Module  EXIT_COMMAND  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE exit_command INPUT.

  PERFORM confirm_save_before_exit.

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
      CLEAR gv_okcode.
      PERFORM save_process.
  ENDCASE.
  CLEAR gv_okcode.

ENDMODULE.
*&---------------------------------------------------------------------*
*&      Module  CHECK_INPUT_VALUE  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE check_input_value INPUT.

  grf_grid->set_changed_status(  iv_changed = abap_on ).
*  grf_grid->set_changed_status( iv_name = 'ALV_GRID' iv_changed = abap_on ).
ENDMODULE.
*&---------------------------------------------------------------------*
*&      Module  NEW_TYPE  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE new_posttype INPUT.

*입출금 처리유형' = 'M' or Initial 인 경우에는
*'펌뱅킹 출금 상세유형' 및 '펌뱅킹 입금 상세유형'의 필드 입력 비활성화 처리
*gs_data-zfb_post_type
  CLEAR gv_edit.
  CASE gs_data-zfb_post_type.
    WHEN 'M' OR ''.
      gv_edit = zfb01_x.
      CLEAR : gs_data-zfb_set_outdt, gs_data-zfb_set_indt.
      CLEAR : gs_data-gsber, gs_data-gtext.
  ENDCASE.

ENDMODULE.
*&---------------------------------------------------------------------*
*&      Module  GET_BANKA  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE get_banka INPUT.

  SELECT SINGLE *
    FROM t012
    INTO @DATA(ls_t012)
   WHERE bukrs = @gs_data-bukrs
     AND hbkid = @gs_data-hbkid.
  IF sy-subrc = 0.
    SELECT SINGLE banka
      FROM bnka
      INTO gs_data-banka
     WHERE banks = gs_t001-land1
       AND bankl = ls_t012-bankl.
  ELSE.
    gv_err = zfb01_x.
    MESSAGE i000 WITH TEXT-e01.
  ENDIF.

ENDMODULE.
*&---------------------------------------------------------------------*
*&      Module  GET_HKONTTEXT  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE get_hkonttxt INPUT.

  CLEAR gs_data-txt50.
  gs_data-txt50 = grf_grid->get_txt50( gs_data-hkont ).

ENDMODULE.
*&---------------------------------------------------------------------*
*&      Module  GET_INTXT  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE get_intxt INPUT.

  CLEAR gs_data-txt20_in.
  gs_data-txt20_in = grf_grid->get_txt20( gs_data-zhkont_in ).

ENDMODULE.
*&---------------------------------------------------------------------*
*&      Module  GET_OUTTXT  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE get_outtxt INPUT.

  CLEAR gs_data-txt20_out.
  gs_data-txt20_out = grf_grid->get_txt20( gs_data-zhkont_out ).

ENDMODULE.
*&---------------------------------------------------------------------*
*&      Module  CHK_BANKN  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE chk_bankn INPUT.

*3.	신규 / 변경 처리 시, ‘은행 계좌 번호’ 에 대한 검증 처리 로직 추가
*A.	‘-‘ 입력값이 있는 경우 제거 처리
*#  GS_SAVE-ZFB_BANKN  값 변경
  REPLACE ALL OCCURRENCES OF '-' IN gs_data-zfb_bankn  WITH ''.

*B.	A 처리 후, 숫자 외 입력값 여부 점검
*#  숫자 외 문자 값이 있을 경우, ERROR 메시지 처리 : ‘은행 계좌 번호는 숫자만 입력이 가능합니다.’
  DATA   l_htype  LIKE  dd01v-datatype.
  CALL FUNCTION 'NUMERIC_CHECK'
    EXPORTING
      string_in = gs_data-zfb_bankn
    IMPORTING
      htype     = l_htype.
  IF l_htype <> 'NUMC'.
    gv_err = zfb01_x.
    MESSAGE s000 DISPLAY LIKE zfb01_info WITH TEXT-e07.
  ENDIF.

ENDMODULE.
*&---------------------------------------------------------------------*
*&      Module  SET_OUTDT  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE set_outdt INPUT.

*CLEAR gs_data-zfb_set_outdt.
ENDMODULE.
*&---------------------------------------------------------------------*
*&      Module  SET_INDT  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE set_indt INPUT.

  CASE gs_data-zfb_set_indt.
    WHEN 'I2'.
    WHEN OTHERS.
      CLEAR : gs_data-gsber, gs_data-gtext.
  ENDCASE.

  grf_grid->set_changed_status(  iv_changed = abap_on ).
*  grf_grid->set_changed_status( iv_name = 'ALV_GRID' iv_changed = abap_on ).
ENDMODULE.
