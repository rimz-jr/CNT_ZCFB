*&---------------------------------------------------------------------*
*& Include          ZCFBC001S01
*&---------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b01 WITH FRAME TITLE TEXT-b01.
  PARAMETERS: pa_bukrs TYPE bukrs OBLIGATORY MEMORY ID buk
                                  MATCHCODE OBJECT c_t001.
  SELECT-OPTIONS: so_hbkid FOR t012k-hbkid.    "주거래은행
  SELECT-OPTIONS: so_hktid FOR t012k-hktid.    "계좌 ID
  SELECT-OPTIONS: so_bankn FOR t012k-bankn.    "은행계좌번호
  SELECT-OPTIONS: so_hkont FOR t012k-hkont.    "예금 계정코드
SELECTION-SCREEN END OF BLOCK b01.


*AT SELECTION-SCREEN.
*  PERFORM screen_event USING sy-ucomm.
*
*AT SELECTION-SCREEN ON pa_bukrs.
*
*AT SELECTION-SCREEN ON VALUE-REQUEST FOR pa_bukrs.
*
*AT SELECTION-SCREEN OUTPUT.
*  PERFORM modify_screen.
