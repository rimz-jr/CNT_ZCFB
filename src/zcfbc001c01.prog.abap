*&---------------------------------------------------------------------*
*& Include          ZCFBC001C01
*&---------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*& DEFINITION lcl_ca_grid_tool
*&---------------------------------------------------------------------*
CLASS lcl_ca_grid_tool DEFINITION  INHERITING FROM zcl_ca_grid_tool.

  PUBLIC SECTION.
    METHODS check_required IMPORTING iv_val        TYPE any
                           RETURNING VALUE(rv_err) TYPE abap_bool.

    METHODS get_txt50  IMPORTING iv_hkont        TYPE ska1-saknr
                       RETURNING VALUE(rv_txt50) TYPE skat-txt50.

    METHODS get_txt20  IMPORTING iv_hkont        TYPE ska1-saknr
                       RETURNING VALUE(rv_txt20) TYPE skat-txt20.

    METHODS get_single_value IMPORTING iv_name                TYPE domname
                                       iv_value               TYPE domvalue_l  "ddtext
                             RETURNING VALUE(rs_dd07v_ddtext) TYPE dd07v-ddtext.

ENDCLASS.
CLASS lcl_event_handler DEFINITION.
  PUBLIC SECTION.
  METHODs :
      handle_user_command   FOR EVENT user_command   OF cl_gui_alv_grid IMPORTING e_ucomm,
      handle_toolbar        FOR EVENT toolbar        OF cl_gui_alv_grid IMPORTING e_object e_interactive,
      handle_button_click   FOR EVENT button_click   OF cl_gui_alv_grid IMPORTING es_col_id es_row_no.


ENDCLASS.
*&---------------------------------------------------------------------*
*& IMPLEMENTATION lcl_ca_grid_tool
*&---------------------------------------------------------------------*
CLASS lcl_ca_grid_tool IMPLEMENTATION.
*--------------------------------------------------------------------*
*>>Program dependent methods
*--------------------------------------------------------------------*
  METHOD check_required.
    IF iv_val IS INITIAL.
      rv_err = abap_true.
      MESSAGE s012 DISPLAY LIKE zfb01_error.
    ENDIF.
  ENDMETHOD.
  METHOD get_txt50.
    PERFORM get_txt50  USING iv_hkont
                       CHANGING rv_txt50.
  ENDMETHOD.
  METHOD get_txt20.
    PERFORM get_txt20  USING iv_hkont
                       CHANGING rv_txt20.
  ENDMETHOD.
  METHOD get_single_value.
    PERFORM get_single_value USING iv_name
                                   iv_value
                            CHANGING rs_dd07v_ddtext.

  ENDMETHOD.
*  METHOD on_evt_alv_button_click.
*    PERFORM on_evt_alv_button_click USING ev_name
*                                          es_col_id
*                                          es_row_no.
*  ENDMETHOD.
*  METHOD on_evt_user_command.
*    PERFORM on_evt_user_command USING ev_name
*                                      e_ucomm
*                                      rv_skip.
*  ENDMETHOD.
*  METHOD on_set_fcat.
*    PERFORM on_set_fcat USING iv_name
*                              ct_fcat.
*  ENDMETHOD.
*  METHOD on_set_layout.
*    PERFORM on_set_layout USING iv_name
*                                cs_layo.
*  ENDMETHOD.
*  METHOD on_evt_toolbar.
*    PERFORM on_evt_toolbar USING ev_name
*                                 e_object.
*  ENDMETHOD.
*  METHOD on_set_drop_down.
*    PERFORM on_set_drop_down USING iv_name
*                                   et_drop_down
*                                   et_drop_down_alias.
*  ENDMETHOD.
ENDCLASS.

CLASS lcl_event_handler IMPLEMENTATION.

  METHOD handle_user_command.
    PERFORM on_evt_user_command USING e_ucomm  .

  ENDMETHOD.

  METHOD handle_toolbar.
    PERFORM on_evt_toolbar USING e_object e_interactive.
  ENDMETHOD.


  METHOD handle_button_click  .
    PERFORM on_evt_alv_button_click  USING    es_col_id es_row_no .

  ENDMETHOD .

ENDCLASS.
