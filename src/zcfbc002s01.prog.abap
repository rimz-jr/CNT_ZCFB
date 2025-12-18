*&---------------------------------------------------------------------*
*& Include          ZCFBC002S01
*&---------------------------------------------------------------------*

SELECTION-SCREEN BEGIN OF BLOCK b01 WITH FRAME TITLE TEXT-b01.
  PARAMETERS: pa_bukrs     TYPE bukrs MEMORY ID buk MATCHCODE OBJECT c_t001 OBLIGATORY.
  SELECT-OPTIONS: so_date  FOR  bkpf-budat OBLIGATORY,
                  so_bank  FOR  zcfbt1020-bankcd,
                  so_acct  FOR  zcfbt1020-acct_no,
                  so_curr FOR  zcfbt1020-currcd.

  SELECTION-SCREEN SKIP 1.

  SELECTION-SCREEN BEGIN OF BLOCK b02 WITH FRAME TITLE TEXT-b02.
    PARAMETERS: pa_chk1 AS CHECKBOX DEFAULT abap_true,
                pa_chk2 AS CHECKBOX DEFAULT abap_true.
  SELECTION-SCREEN END OF BLOCK b02.
SELECTION-SCREEN END OF BLOCK b01.

PARAMETERS: p_bdcmd TYPE ctu_mode DEFAULT 'N',
            p_auto  TYPE char01 NO-DISPLAY.
