*&---------------------------------------------------------------------*
*& Include          ZCFBC003A01
*&---------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*& Form set_screen
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM set_screen .

  IF grf_grid->get_grid( ) IS NOT BOUND.
    PERFORM set_alv_grid.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_alv_grid
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM set_alv_grid .
*  grf_grid->set_grid_display(
  grf_grid->set_display(
    EXPORTING
*     IV_NAME             = 'ALV_GRID'
      is_set_event        = VALUE #( drop_down = abap_on )
      is_button           = VALUE #( )
      iv_head_height      = 70           "   ALV LIST HIGTH
      iv_with_html_header = abap_on   "   ALV LIST HEADER
*     IS_GRID_OPTION      =
*     IS_TOOL_OPTION      =
*     IRF_CONTAINER       =
    CHANGING
      ct_data             = gt_disp ).
ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_set_fcat
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      <-- CT_FCAT
*&---------------------------------------------------------------------*
FORM on_set_fcat  USING "  pv_name
                          pt_fcat   TYPE lvc_t_fcat.

  DEFINE _l_fcat.
    <ls_fcat>-coltext     = &1.
    <ls_fcat>-key         = &2.
    <ls_fcat>-col_pos     = &3.
    <ls_fcat>-just        = &4.
    <ls_fcat>-no_out      = &5.
    <ls_fcat>-tech        = &6.
    <ls_fcat>-outputlen   = &7.
    <ls_fcat>-edit        = &8.
    <ls_fcat>-emphasize   = &9.
  END-OF-DEFINITION.

  LOOP AT pt_fcat ASSIGNING FIELD-SYMBOL(<ls_fcat>).
    CASE <ls_fcat>-fieldname.
*      WHEN 'STATUS'.    _l_fcat TEXT-001 'X' '1'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'KURST'.    _l_fcat '' 'X' '1'  'L' ' ' ' ' 8  ' ' ' '.
      WHEN 'DDTEXT'.    _l_fcat TEXT-002 'X' '2'  'L' ' ' ' ' 10  ' ' ' '.
      WHEN 'GDATU'.    _l_fcat TEXT-012 'X' '3'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'INSTALMENT'.    _l_fcat TEXT-013 'X' '4'  'R' ' ' ' ' 8  ' ' ' '.
      WHEN 'FCURR'.    _l_fcat '' 'X' '5'  'L' ' ' ' ' 8  ' ' ' '.
      WHEN 'LTEXT'.    _l_fcat TEXT-003 'X' '6'  'L' ' ' ' ' 8  ' ' ' '.
      WHEN 'TCURR'.    _l_fcat '' 'X' '7'  'L' ' ' ' ' 8  ' ' ' '.
      WHEN 'BULLETINTIME'.    _l_fcat TEXT-004 'X' '8'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'CASHBUY'.    _l_fcat TEXT-005 '' '9'  'R' ' ' ' ' 8  ' ' ' '.
      WHEN 'CASHSELL'.    _l_fcat TEXT-006 '' '10'  'R' ' ' ' ' 8  ' ' ' '.
      WHEN 'TRANSFERSEND'.    _l_fcat TEXT-007 '' '11'  'R' ' ' ' ' 8  ' ' ' '.
      WHEN 'TRANSFERRECEIVE'.    _l_fcat TEXT-008 '' '12'  'R' ' ' ' ' 8  ' ' ' '.
      WHEN 'TRADBASICRATE'.    _l_fcat TEXT-009 '' '13'  'R' ' ' ' ' 8  ' ' 'C500'.
      WHEN 'EXCHANGECOMRATE'.    _l_fcat TEXT-010 '' '14'  'R' ' ' ' ' 8  ' ' ' '.
      WHEN 'FOREIGNCHEQUERATE'.    _l_fcat TEXT-011 '' '15'  'R' ' ' ' ' 8  ' ' ' '.
      WHEN OTHERS.      <ls_fcat>-tech = abap_on.
    ENDCASE.
  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_set_layout
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> IV_NAME
*&      --> CS_LAYO
*&---------------------------------------------------------------------*
FORM on_set_layout  USING    "pv_name
                             cs_layo TYPE lvc_s_layo.

  cs_layo-zebra = zfb01_x.

ENDFORM.
