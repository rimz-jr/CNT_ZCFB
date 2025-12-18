*&---------------------------------------------------------------------*
*& Include          ZCFBC001O01
*&---------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*& Module STATUS_0100 OUTPUT
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
MODULE status_0100 OUTPUT.

*  gt_fcode = VALUE #( ( 'SAVE' ) ).
*
*  SET TITLEBAR  '0100' WITH TEXT-t01.

  CASE sy-dynnr.
    WHEN '0100'.
      SET TITLEBAR  '0100' WITH TEXT-t01.
      gt_fcode = VALUE #( ( zfb01_save ) ).
    WHEN OTHERS.
      SET TITLEBAR  '0100' WITH TEXT-t02.
      gt_fcode = VALUE #( ).
  ENDCASE.

  SET PF-STATUS '0100' EXCLUDING gt_fcode.

ENDMODULE.
*&---------------------------------------------------------------------*
*& Module SET_PBO OUTPUT
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
MODULE set_pbo OUTPUT.
  PERFORM set_screen.
ENDMODULE.
*&---------------------------------------------------------------------*
*& Module MODIFY_SCREEN OUTPUT
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
MODULE modify_screen OUTPUT.

  LOOP AT SCREEN.
    CASE screen-group2.
      WHEN 'REQ'.
        screen-required = 2.
      WHEN 'KEY'.
        IF gv_mode = zfb01_new.
          screen-required = 2.
        ELSE.
          screen-input = 0.
        ENDIF.
    ENDCASE.
    IF screen-group1 = 'MOD'.
      IF  gv_edit = zfb01_x.
        screen-input = 0.
      ELSE.
        screen-input = 1.
      ENDIF.
    ENDIF.
    IF screen-group3 = 'MCD'.
      IF gs_data-zfb_set_indt IS NOT INITIAL.
        IF gs_data-zfb_set_indt = 'I2'.
          screen-required = 2.
          screen-input = 1.
        ELSE.
          screen-input = 0.
        ENDIF.
      ENDIF.
    ENDIF.
    IF screen-group3 = 'MDD'.
      IF gs_data-zfb_post_type IS NOT INITIAL.
        IF gs_data-zfb_post_type = 'A'.
          screen-input = 1.
        ELSE.
          screen-input = 0.
        ENDIF.
      ENDIF.
    ENDIF.

    MODIFY SCREEN.
  ENDLOOP.

ENDMODULE.
