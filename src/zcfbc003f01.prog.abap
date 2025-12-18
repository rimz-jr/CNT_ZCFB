*&---------------------------------------------------------------------*
*& Include          ZCFBC003F01
*&---------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*& Form initialization
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM initialization .

ENDFORM.
*&---------------------------------------------------------------------*
*& Form modify_screen
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM modify_screen .
  LOOP AT SCREEN .
    CASE screen-group1.
      WHEN 'SET'.
        screen-input = 0.
        MODIFY SCREEN.
    ENDCASE.
  ENDLOOP.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form create_obj
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM create_obj .

  grf_util = NEW ZCL_CA_UTIL( ).
  grf_grid = NEW lcl_ca_grid_tool( ).

ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_data
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM get_data .

*1. 조회조건의 ‘조회 일자’ 형변환 처리 후 @LT_GDATU 에 지정
*CONVERSION_EXIT_INVT_INPUT
  RANGES lr_gdatu FOR tcurr-gdatu.
  LOOP AT so_datum.

    lr_gdatu = so_datum.

    IF so_datum-high IS NOT INITIAL.
      PERFORM set_gdatu : USING so_datum-low  CHANGING lr_gdatu-high,
                          USING so_datum-high CHANGING lr_gdatu-low.
    ELSE.
      PERFORM set_gdatu USING so_datum-low CHANGING lr_gdatu-low.
    ENDIF.

    APPEND lr_gdatu.

  ENDLOOP.

*2. TCURR 테이블에서 조회조건에 해당하는 환율 정보를 읽어옴.
  SELECT *
    FROM tcurr
    INTO CORRESPONDING FIELDS OF TABLE @gt_disp
   WHERE kurst EQ @pa_kurst    "환율 유형
     AND fcurr IN @so_fcurr    "소스 통화
     AND tcurr EQ @pa_tcurr    "대상 통화
     AND gdatu IN @lr_gdatu.   "환율 효력 시작일(조회 일자)

*gdatu(환율 효력 시작일) conversion
  SELECT DISTINCT a~gdatu AS gdatu, 00000000 AS basicdate
    FROM @gt_disp AS a
    INTO TABLE @DATA(lt_gdatu).

  LOOP AT lt_gdatu INTO DATA(ls_gdatu).
    PERFORM set_basicdate USING ls_gdatu-gdatu CHANGING ls_gdatu-basicdate.
    MODIFY lt_gdatu FROM ls_gdatu.
  ENDLOOP.
************************************************************

*3.	ZCFBT0030 테이블에서 조회조건에 해당하는 환율 정보를 읽어옴.
  SELECT fcode,
         basicdate,
         instalment,
         isocode,
         CAST( bulletintime AS TIMS ) AS bulletintime,
         isoname,
         cashbuy,
         cashsell,
         transfersend,
         transferreceive,
         tcbuy,
         foreignchequesell,
         tradbasicrate,
         exchangecomrate,
         foreignchequerate
    FROM zcfbt0030
   WHERE isocode   IN @so_fcurr    "소스 통화
     AND basicdate IN @so_datum    "고시일자(조회 일자)
    INTO TABLE @DATA(lt_0030).
  SORT lt_0030 BY basicdate isocode.

  LOOP AT gt_disp ASSIGNING FIELD-SYMBOL(<ls_disp>).
    READ TABLE lt_gdatu INTO ls_gdatu WITH KEY gdatu = <ls_disp>-gdatu.
    READ TABLE lt_0030 INTO DATA(ls_0030) WITH KEY basicdate = ls_gdatu-basicdate
                                                   isocode = <ls_disp>-fcurr
                                                   BINARY SEARCH.
    IF sy-subrc IS INITIAL.
      <ls_disp> = CORRESPONDING #( BASE ( <ls_disp> ) ls_0030  ).

      "고시기관
      <ls_disp>-ddtext = ZCL_CA_GRID_TOOL=>get_domain_text( iv_value  = <ls_disp>-fcode
                                                    iv_domain = 'ZCDFB_FCODE' ).

      "소스통화명
      <ls_disp>-ltext = ls_0030-isoname.

    ELSE.
      "표준 환율 등록 처리 데이터가 있는 경우
      DATA: LV_UKURS TYPE UKURS_CURR.

      CLEAR LV_UKURS.
      SELECT SINGLE UKURS INTO @LV_UKURS
        FROM TCURR
       WHERE kurst EQ @<LS_DISP>-KURST
         AND fcurr EQ @<LS_DISP>-FCURR
         AND tcurr EQ @<LS_DISP>-TCURR
         AND gdatu EQ @<LS_DISP>-GDATU.
      IF SY-SUBRC = 0.
        <LS_DISP>-TRADBASICRATE = LV_UKURS.
      ENDIF.

    ENDIF.

  ENDLOOP.


*
  IF GT_DISP[] IS NOT INITIAL.
    MESSAGE S004 WITH  |{ lines( gt_disp ) }|. "& 건을 조회하였습니다.
  ELSE.
    MESSAGE S003 DISPLAY LIKE ZFB01_E.
    LEAVE LIST-PROCESSING.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_gdatu
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> SO_DATUM_LOW
*&      <-- LR_GDATU_LOW
*&---------------------------------------------------------------------*
FORM set_gdatu  USING    po_datum
                CHANGING pr_gdatu.

  CALL FUNCTION 'CONVERSION_EXIT_INVDT_INPUT'
    EXPORTING
      input  = po_datum
    IMPORTING
      output = pr_gdatu.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_basicdate
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> <LS_DISP>_GDATU
*&      <-- LV_BASICDATE
*&---------------------------------------------------------------------*
FORM set_basicdate  USING    p_gdatu
                    CHANGING pv_basicdate.

  DATA lv_basicdate(10).
  CALL FUNCTION 'CONVERSION_EXIT_INVDT_OUTPUT'
    EXPORTING
      input  = p_gdatu
    IMPORTING
      output = lv_basicdate.

  REPLACE  ALL OCCURRENCES OF '.' IN lv_basicdate WITH ''.
  pv_basicdate = lv_basicdate.

ENDFORM.
