*----------------------------------------------------------------------*
***INCLUDE LZCFB01F01.
*----------------------------------------------------------------------*
*----------------------------------------------------------------------*
***INCLUDE LZFB_FG001F01.
*----------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*& Form make_message
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> ES_MSG
*&      <-- LS_SAVE_MESSAGE
*&---------------------------------------------------------------------*
FORM make_message  USING    ps_msg TYPE fimsg
                   CHANGING ps_message.

*  DATA lv_msg(50).
  CALL FUNCTION 'FORMAT_MESSAGE'
    EXPORTING
      id        = ps_msg-msgid
*     LANG      = '-D'
      no        = ps_msg-msgno
      v1        = ps_msg-msgv1
      v2        = ps_msg-msgv2
      v3        = ps_msg-msgv3
      v4        = ps_msg-msgv4
    IMPORTING
      msg       = ps_message  "lv_msg
    EXCEPTIONS
      not_found = 1
      OTHERS    = 2.
*  IF sy-subrc = 0.
*    ps_message = lv_msg.
*  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_info
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> LS_SAVE_BUKRS
*&      <-- LV_BUKRS
*&      <-- LV_BP
*&---------------------------------------------------------------------*
FORM set_info  USING    pv_bukrs
               CHANGING ls_t001 TYPE t001
                        pv_bp
                        pv_hkont.

  CLEAR ls_t001.
  SELECT SINGLE *
    FROM t001
    INTO ls_t001
   WHERE bukrs = pv_bukrs.


 " ZCL_CA_UTIL
*  DATA(ls_info) = zcl_ca_common_util=>get_ca_code_value( iv_cd_class    = 'FB0001'
*                                                         iv_cd_code     = pv_bukrs ).

*  CLEAR : pv_bp, pv_hkont.
*  pv_bp = ls_info-ref1.
*  pv_hkont = ls_info-ref2.

ENDFORM.
