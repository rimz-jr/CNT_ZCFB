*&---------------------------------------------------------------------*
*& Include          ZCFBC003S01
*&---------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b01 WITH FRAME TITLE TEXT-b01.

  PARAMETERS : pa_kurst TYPE kurst_curr OBLIGATORY DEFAULT zfb01_m MODIF ID set.  "환율 유형
  PARAMETERS : pa_tcurr TYPE tcurr_curr OBLIGATORY DEFAULT zfb01_krw MODIF ID set."대상 통화
  SELECT-OPTIONS : so_fcurr FOR tcurr-fcurr.                     "소스 통화
  SELECT-OPTIONS : so_datum FOR sy-datum OBLIGATORY DEFAULT sy-datum. "조회일자

SELECTION-SCREEN END OF BLOCK b01.

*AT SELECTION-SCREEN.
*  PERFORM screen_event USING sy-ucomm.
*
*AT SELECTION-SCREEN ON pa_bukrs.
*
*AT SELECTION-SCREEN ON VALUE-REQUEST FOR pa_bukrs.
*
AT SELECTION-SCREEN OUTPUT.
  PERFORM modify_screen.
