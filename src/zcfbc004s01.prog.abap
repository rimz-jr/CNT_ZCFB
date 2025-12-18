*&---------------------------------------------------------------------*
*& Include          ZFBC1110S01
*&---------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b01 WITH FRAME TITLE TEXT-b01.

  PARAMETERS: pa_bukrs TYPE bukrs MEMORY ID buk MATCHCODE OBJECT c_t001 OBLIGATORY.
  SELECT-OPTIONS: so_netdt FOR bseg-netdt  MODIF ID aft.
  SELECT-OPTIONS: so_kidno FOR bsik-kidno  MODIF ID bfe.
  SELECT-OPTIONS: so_lifnr FOR bsik-lifnr,
                  so_zlsch FOR bsik-zlsch,
                  so_zterm FOR bsik-zterm  MODIF ID bfe.
  SELECTION-SCREEN SKIP 1.
  SELECT-OPTIONS: so_blart FOR bsik-blart,
                 so_budat FOR bsik-budat,
                 so_belnr FOR bsik-belnr.
  SELECTION-SCREEN SKIP 1.
  PARAMETERS: pa_cb AS CHECKBOX DEFAULT 'X' MODIF ID aft.
  PARAMETERS: P_PYEXC AS CHECKBOX DEFAULT 'X'.

SELECTION-SCREEN END OF BLOCK b01.


SELECTION-SCREEN BEGIN OF BLOCK b02 WITH FRAME TITLE TEXT-b02.
  SELECTION-SCREEN BEGIN OF LINE.
    PARAMETERS: rb_bfe RADIOBUTTON GROUP gr1 DEFAULT 'X' USER-COMMAND rd1.
    SELECTION-SCREEN COMMENT 05(15) TEXT-r01 FOR FIELD rb_bfe.
    PARAMETERS: rb_aft RADIOBUTTON GROUP gr1 MODIF ID md2.
    SELECTION-SCREEN COMMENT 25(15) TEXT-r02 FOR FIELD rb_aft.
  SELECTION-SCREEN END OF LINE.
SELECTION-SCREEN END OF BLOCK b02.

*AT SELECTION-SCREEN.
*  PERFORM screen_event USING sy-ucomm.
*
*AT SELECTION-SCREEN ON pa_bukrs.
*
*AT SELECTION-SCREEN ON VALUE-REQUEST FOR pa_bukrs.
*
AT SELECTION-SCREEN OUTPUT.
  PERFORM modify_screen.
