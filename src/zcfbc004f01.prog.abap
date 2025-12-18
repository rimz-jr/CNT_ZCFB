*&---------------------------------------------------------------------*
*& Include          ZFBC1110F01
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

*. 날짜 매개변수
  PERFORM set_gv_dtype.

*. 펌뱅킹 지급취소 불가 상태값 관리
  PERFORM set_gr_zfbstat.



ENDFORM.
*&---------------------------------------------------------------------*
*& Form modify_screen
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM modify_screen.
  LOOP AT SCREEN.
    IF rb_bfe = 'X'.    " 지급확정 전
      IF screen-group1 = 'AFT'.
        screen-input     = 1.
        screen-invisible = 0.
      ELSEIF screen-group1 = 'BFE'.
        screen-input     = 0.
        screen-invisible = 1.
      ENDIF.
      MODIFY SCREEN.
    ELSE.               " 지급확정 후
      IF screen-group1 = 'AFT'.
        screen-input     = 0.
        screen-invisible = 1.
      ELSEIF screen-group1 = 'BFE'.
        screen-input     = 1.
        screen-invisible = 0.
      ENDIF.
      MODIFY SCREEN.
    ENDIF.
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

*  grf_util = NEW zcl_ca_common_util( ).
  grf_grid = NEW lcl_ca_grid_tool( ).

ENDFORM.
*&---------------------------------------------------------------------*
*& Form check_authority
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM check_authority .

  ZCL_CA_GRID_TOOL=>authority_check( EXPORTING iv_bukrs = pa_bukrs
                                       RECEIVING rv_subrc =
                                       DATA(lv_subrc) ).
  IF lv_subrc NE 0.
    LEAVE PROGRAM.
  ELSE.
    CLEAR gs_t001.
    SELECT SINGLE *
      FROM t001
      INTO gs_t001
     WHERE bukrs = pa_bukrs.

    "예금주조회 요청 API 호출 매개변수 지정
    SELECT SINGLE stcd2 INTO @gv_bizno
      FROM j_1bbranch
     WHERE bukrs = @pa_bukrs.

    CASE pa_bukrs.
      WHEN 'CTDF'.
        gv_channel = 'CNT'.

      WHEN OTHERS.
    ENDCASE.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form lock_program
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM lock_program .

  IF ZCL_CA_UTIL=>process_lock( iv_job = |{ sy-cprog }_{ COND #(
  WHEN pa_bukrs IS INITIAL THEN '@@' ELSE pa_bukrs ) }| ) IS INITIAL.

  ELSE.
    gv_exit = abap_on.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form mass_change
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM mass_change .

  CLEAR gs_chc.
  CALL SCREEN 0200 STARTING AT 30 5 ENDING AT 110 20.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_payment
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM set_payment .

  DATA lt_fields TYPE STANDARD TABLE OF sval.

  CLEAR gv_datum.

  APPEND VALUE #( tabname = 'BKPF' fieldname = 'BUDAT' fieldtext =
  '집행일자' ) TO lt_fields.

  CALL FUNCTION 'POPUP_GET_VALUES'
    EXPORTING
      popup_title     = '[FB] 지급확정'
    TABLES
      fields          = lt_fields
    EXCEPTIONS
      error_in_fields = 1
      OTHERS          = 2.
  IF lt_fields[ 1 ]-value IS NOT INITIAL.
    DATA(lv_datum) = lt_fields[ 1 ]-value.
    IF  lv_datum < sy-datum.
      MESSAGE i000 WITH TEXT-m17.  "집행일자는 과거를 지정할 수 없습니다.
    ELSE.
      "집행일자
      gv_datum =  COND #( WHEN lv_datum >= sy-datum THEN lv_datum ELSE
      '00000000' ).
    ENDIF.
  ENDIF.

  IF gv_datum IS INITIAL.
    gv_chk = zfb01_error.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form check_line
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> DATA(LV_CHK)
*&---------------------------------------------------------------------*
FORM check_line  USING    pv_chk.

*선택된 ROW 가 없는 경우 에러 처리
  DATA ls_disp LIKE gs_disp.

  grf_grid->get_grid( )->get_selected_rows( IMPORTING et_index_rows =
  DATA(lt_index) ).

  TRY.
      ls_disp = CORRESPONDING #( gt_disp[ lt_index[ 1 ]-index ] ).
    CATCH cx_root.
      MESSAGE s013 DISPLAY LIKE zfb01_warning.  "선택된 항목이 없습니다
      pv_chk = abap_true.
  ENDTRY.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form make_message
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> LT_ERRTAB[]
*&---------------------------------------------------------------------*
FORM make_message  CHANGING pv_msg.

  CALL FUNCTION 'MESSAGE_TEXT_BUILD'
    EXPORTING
      msgid               = gt_msgtab-msgid
      msgnr               = gt_msgtab-msgnr
      msgv1               = gt_msgtab-msgv1
      msgv2               = gt_msgtab-msgv2
      msgv3               = gt_msgtab-msgv3
      msgv4               = gt_msgtab-msgv4
    IMPORTING
      message_text_output = pv_msg.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form DYNPRO
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> P_
*&      --> P_
*&      --> P_
*&---------------------------------------------------------------------*
FORM dynpro USING p_dynbegin p_name p_value.

  IF p_dynbegin = 'X'.
    CLEAR gt_bdcdata.
    MOVE:    p_name    TO gt_bdcdata-program,
             p_value   TO gt_bdcdata-dynpro,
            'X'        TO gt_bdcdata-dynbegin.
    APPEND  gt_bdcdata.

  ELSE.
    CLEAR gt_bdcdata.
    MOVE:    p_name    TO gt_bdcdata-fnam,
             p_value   TO gt_bdcdata-fval.
    APPEND   gt_bdcdata.

  ENDIF.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form bdc_document_lock
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> LT_DISP
*&---------------------------------------------------------------------*
FORM bdc_document_lock  USING pt_rows TYPE lvc_t_row.


*. Index 저장
  PERFORM set_ucomm_index USING pt_rows.

*.
  PERFORM bdc_lock_ap.
  PERFORM bdc_lock_dr.

*. ALV REFRESH 처리
  grf_grid->get_grid( )->refresh_table_display( ).

ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_mass_chg
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM set_mass_chg  USING    pv_gubun
                   CHANGING ps_disp  TYPE ts_disp.

*-- 처리결과 ALV 반영
  "지급조건 변경
  IF ps_disp-zterm IS NOT INITIAL.
    PERFORM set_chg_zterm CHANGING ps_disp.
    PERFORM set_bankn     CHANGING ps_disp.
  ENDIF.

  "지급예정일 변경
  PERFORM set_netdt       CHANGING ps_disp.

  "변경대상이 되는 송장참조 내역 BDC 추가 처리 및 ALV 반영
  CHECK pv_gubun EQ gc_ap.
  PERFORM set_chg_rebzg   USING ps_disp.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_chg_zterm
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM set_chg_zterm  CHANGING ps_disp TYPE ts_disp.

  "지급조건명
  SELECT SINGLE text1 INTO ps_disp-text1
    FROM t052u
   WHERE spras = sy-langu
     AND zterm = ps_disp-zterm.

  "지급방법
  SELECT SINGLE zlsch INTO ps_disp-zlsch
    FROM t052
   WHERE zterm = ps_disp-zterm.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_netdt
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      <-- PS_DISP
*&---------------------------------------------------------------------*
FORM set_netdt  CHANGING ps_disp TYPE ts_disp.

  SELECT SINGLE netdt INTO ps_disp-netdt
    FROM bseg
   WHERE bukrs = pa_bukrs
     AND belnr = ps_disp-belnr
     AND gjahr = ps_disp-budat+0(4)
     AND buzei = ps_disp-buzei.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_payment_data
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM get_payment_data .

  CASE zfb01_x.
    WHEN rb_bfe.
      PERFORM get_data_bfe.

    WHEN rb_aft.
      PERFORM get_data_aft.
  ENDCASE.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_data_bfe
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM get_data_bfe .

  DATA: LT_ZCFIT0040      LIKE ZCFIT0040 OCCURS 0 WITH HEADER LINE.

  SELECT *
    INTO CORRESPONDING FIELDS OF TABLE LT_ZCFIT0040
    FROM ZCFIT0040
    .



*-- BSIK 추출
  SELECT b~bukrs  AS bukrs,  "회사코드
         b~lifnr  AS lifnr,  "구매처
         l~name1  AS name1,  "구매처명
         c~netdt  AS netdt,  "지급만기일
         b~kidno  AS kidno,  "지급 참조
         b~augbl  AS augbl,
         b~waers  AS waers,  "통화키
         CAST( CASE b~shkzg
               WHEN @zfb01_s THEN b~wrbtr * -1
               ELSE b~wrbtr END AS CURR( 23, 2 ) ) AS wrbtr, ""거래금액
         CAST( CASE b~shkzg
               WHEN @zfb01_s THEN b~dmbtr * -1
               ELSE b~dmbtr END AS CURR( 23, 2 ) ) AS dmbtr, "현지통화금액
         b~zlspr  AS zlspr,  "지급보류
         b~zlsch  AS zlsch,  "지급방법
         b~zterm  AS zterm,  "지급조건
         t~text1  AS text1,  "지급조건명
         b~blart  AS blart,  "전표유형
         b~budat  AS budat,  "전기일
         b~zfbdt  AS zfbdt,
         b~gjahr  AS gjahr,  "회계연도
         b~belnr  AS belnr,  "전표번호
         b~buzei  AS buzei,  "개별항목
         b~rebzg  AS rebzg,  "송장참조번호
         b~rebzj  AS rebzj,  "송장참조 회계연도
         b~rebzz  AS rebzz,  "송장참조 개별항목
         b~hkont  AS hkont,  "계정
         s~txt20  AS txt20,  "계정명
         b~sgtxt  AS sgtxt,  "적요
         b~bvtyp  AS bvtyp,  "파트너 은행
         b~zuonr  AS zuonr,  "지정
         b~bschl  AS bschl,  "전기키
         b~shkzg  AS shkzg,  "차/대변지시자
         b~awtyp  AS awtyp,  "참조절차
         b~xref3  AS xref3   "참조키

    FROM bsik AS b INNER JOIN bseg AS c
                           ON b~bukrs = c~bukrs
                          AND b~gjahr = c~gjahr
                          AND b~belnr = c~belnr
                          AND b~buzei = c~buzei
                    LEFT JOIN lfa1 AS l
                           ON l~lifnr = b~lifnr
                    LEFT JOIN skat AS s
                           ON s~spras = @gs_t001-spras
                          AND s~ktopl = @gs_t001-ktopl
                          AND s~saknr = b~hkont
                    LEFT JOIN t052u AS t
                           ON t~spras = @gs_t001-spras
                          AND t~zterm = b~zterm
   WHERE b~bukrs EQ @pa_bukrs
     AND c~netdt IN @so_netdt
     AND b~lifnr IN @so_lifnr
     AND b~zlsch IN @so_zlsch
     AND b~zterm IN @so_zterm
     AND b~blart IN @so_blart
     AND b~budat IN @so_budat
     AND b~belnr IN @so_belnr
     AND b~umsks IN ('')
    INTO CORRESPONDING FIELDS OF TABLE @gt_temp.


  "지급제외 안보기
  IF P_PYEXC = 'X'.
    LOOP AT LT_ZCFIT0040.
      DELETE GT_TEMP WHERE BUKRS = LT_ZCFIT0040-BUKRS
                       AND GJAHR = LT_ZCFIT0040-GJAHR
                       AND BELNR = LT_ZCFIT0040-BELNR.
    ENDLOOP.
  ENDIF.



  SORT gt_temp BY lifnr
                  shkzg
                  wrbtr DESCENDING.

*-- BKPF 추출
  SELECT b~belnr, b~budat, b~awkey
    FROM @gt_temp AS a INNER JOIN bkpf AS b
                               ON a~bukrs = b~bukrs
                              AND a~belnr = b~belnr
                              AND substring( a~budat,1, 4 ) = b~gjahr
   WHERE b~bukrs = @pa_bukrs
    INTO TABLE @DATA(lt_bkpf).


*-- 펌뱅킹 연계 정보 추출
  PERFORM get_zcfbt1110 USING gt_temp.  "지급확정 관리
  PERFORM get_zcfbt2010 USING gt_temp.  "원화이체 전송
  PERFORM get_zcfbt2020 USING gt_temp.  "해외송금 전송



*-- 가공처리
  LOOP AT gt_temp INTO gs_temp.
    "송장취소 여부 검증 후 반영 처리
    IF gs_temp-awtyp = 'RMRP'.
      DATA(ls_bkpf) =  lt_bkpf[ belnr = gs_temp-belnr
                                budat = gs_temp-budat ].
      IF ls_bkpf IS NOT INITIAL.
        SELECT SINGLE *
          INTO @DATA(ls_rbkp) FROM rbkp
         WHERE belnr = @ls_bkpf-awkey+0(10)
           AND gjahr = @ls_bkpf-awkey+10(4)
           AND stblg <> ''.
        IF sy-subrc = 0.
          CONTINUE.
        ENDIF.
      ENDIF.
    ENDIF.

    gs_disp = CORRESPONDING #( gs_temp ).


    "계좌정보 추출
    PERFORM set_bankn USING gs_disp.
    "송장참조 지정
    PERFORM set_rebzg USING gs_disp.
    "상태값 처리
    PERFORM set_status_bfe USING gs_disp.

    "-- 지급방법 별 AP구분 및 마이너스채무 포함 여부 점검
    IF pa_cb IS INITIAL AND gs_disp-ap_gubun = gc_ex.
      CONTINUE.
    ELSE.
      APPEND gs_disp TO gt_disp.
    ENDIF.


  ENDLOOP.

*.
  SORT gt_disp BY zlsch
                  waers
                  lifnr
                  netdt
                  ap_gubun
                  zfb_pay_zuonr
                  wrbtr DESCENDING.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_bankn
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> GS_DISP
*&---------------------------------------------------------------------*
FORM set_bankn  USING    ps_disp  TYPE ts_disp.


*--------------------------------------------------*
* 지급방법 별 지불계좌 추출
*--------------------------------------------------*
*-- [지급방법 B(원화이체), E(임직원지급), T(해외송금) 인 경우]
*-- 지급방법 A(자동이체), T(계좌이체) 인 경우
  IF ps_disp-zlsch = 'B' OR ps_disp-zlsch = 'E' OR ps_disp-zlsch = 'T'
  OR
     ps_disp-zlsch = 'F'.
    "파트너은행유형이 지정되어 있는 경우
    IF ps_disp-bvtyp IS NOT INITIAL.
      SELECT SINGLE a~banks, a~bankl, a~bankn, a~koinh, a~bkref, b~banka
        INTO ( @ps_disp-banks, @ps_disp-bankl,
               @ps_disp-bankn, @ps_disp-koinh, @ps_disp-bkref,
               @ps_disp-banka )
        FROM lfbk AS a INNER JOIN bnka AS b
                               ON a~banks = b~banks
                              AND a~bankl = b~bankl
       WHERE a~lifnr = @ps_disp-lifnr
         AND a~bvtyp = @ps_disp-bvtyp.

      "파트너은행유형이 지정되지 않은 경우
    ELSE.
      SELECT SINGLE a~bvtyp, a~banks, a~bankl, a~bankn, a~koinh, a~bkref
      , b~banka
        INTO ( @ps_disp-bvtyp, @ps_disp-banks, @ps_disp-bankl,
               @ps_disp-bankn, @ps_disp-koinh, @ps_disp-bkref,
               @ps_disp-banka )
        FROM lfbk AS a INNER JOIN bnka AS b
                               ON a~banks = b~banks
                              AND a~bankl = b~bankl
       WHERE a~lifnr = @ps_disp-lifnr.
    ENDIF.

    "[EnDB] 계좌번호 복호화
*    CALL FUNCTION 'CONVERSION_EXIT_ZNE02_OUTPUT'
*      EXPORTING
*        input  = ps_disp-bankn
*      IMPORTING
*        output = ps_disp-bankn.

    "계좌번호 지정
    ps_disp-zfb_bankn = ps_disp-bankn.

    "계좌번호 18자리인 경우, 지급참조에 지불계좌 추가 자리수 지정여부 처리
    IF strlen( ps_disp-bankn ) = 18 AND ps_disp-bkref IS NOT INITIAL.
      DATA(lv_bkref) = ps_disp-bkref.
      DO 20 TIMES.
        DATA lv_in.
        DATA l_htype  LIKE  dd01v-datatype.

        lv_in = lv_bkref(1).
        CALL FUNCTION 'NUMERIC_CHECK'
          EXPORTING
            string_in = lv_in
          IMPORTING
            htype     = l_htype.
        IF l_htype <> 'NUMC'.
          EXIT.
        ELSE.
          ps_disp-zfb_bankn = ps_disp-zfb_bankn && lv_in.
        ENDIF.
        SHIFT lv_bkref.
      ENDDO.
      CLEAR lv_bkref.
    ENDIF.


*-- 지급방법 D(가상계좌) 인 경우
  ELSEIF ps_disp-zlsch = zfb01_d.
    ps_disp-bvtyp = '가상계좌'.
    ps_disp-banks = gs_t001-land1.
    ps_disp-bankl = ps_disp-xref3+0(3).
    ps_disp-banka    = grf_grid->get_banka( EXPORTING iv_banks =
    ps_disp-banks
                                                      iv_bankl =
                                                      ps_disp-bankl ).
    ps_disp-zfb_bankn = ps_disp-xref3+3(17).


*-- 그 외 지급방법의 경우, 은행계좌 정보 Clear 처리
  ELSE.
    CLEAR: ps_disp-banks,
           ps_disp-bankl,
           ps_disp-bankn,
           ps_disp-koinh,
           ps_disp-bkref,
           ps_disp-banka,
           ps_disp-zfb_bankn.
  ENDIF.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_status_bfe
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> GS_DISP
*&---------------------------------------------------------------------*
FORM set_status_bfe  USING    ps_disp TYPE ts_disp.


*-- 확정 전 점검 항목
  "예금주명 처리 값 반영 대상
  IF ps_disp-zlsch = zfb01_A OR ps_disp-zlsch = zfb01_T OR ps_disp-zlsch = zfb01_e OR
     ps_disp-zlsch = zfb01_f.
    IF ps_disp-depositor IS NOT INITIAL.
      ps_disp-status    = icon_status_ok.
      ps_disp-msg       = TEXT-m11.  "예금주 조회결과가 반영되었습니다
    ENDIF.

    "지급방법, 조건 변경으로 예금주명 지정로직이 필요없는 경우, Clear 처리
  ELSE.
    IF ps_disp-depositor IS NOT INITIAL.
      CLEAR: ps_disp-status, ps_disp-msg.
    ENDIF.
  ENDIF.

  "지급조건 누락 확인
  IF ps_disp-zterm IS INITIAL.
    ps_disp-status  = icon_status_critical.
    ps_disp-msg     = TEXT-m12.   "지급조건이 지정되지 않았습니다.
  ENDIF.

  "지불계좌 누락 확인
  IF ps_disp-zfb_bankn IS INITIAL.
    IF ps_disp-zlsch = zfb01_A OR ps_disp-zlsch = zfb01_T OR ps_disp-zlsch = zfb01_f OR ps_disp-zlsch = zfb01_t .
      ps_disp-status  = icon_status_critical.
      ps_disp-msg     = TEXT-m02. "해당 BP 마스터에 등록된 지불계좌 정보가 없습니다
    ENDIF.
    IF ps_disp-zlsch = zfb01_d.
      ps_disp-status  = icon_status_critical.
      ps_disp-msg     = TEXT-m24. "가상계좌 지급조건은 참조키3(가상계좌번호)가 입력되어야 합니다.
    ENDIF.
  ENDIF.

  "개별지급 대상항목: 미지정 마이너스 개별항목인 경우
  IF ps_disp-ap_gubun      = gc_ex..
    ps_disp-status = icon_no_status.
    ps_disp-msg    = TEXT-m01.
    "마이너스 채무 미결항목은 채무상계 처리가 선행되어야 합니다.
  ENDIF.




*-- 지급확정 후 점검
  "지급확정 여부 상태 값 반영
  IF ps_disp-zlspr IS INITIAL AND ps_disp-kidno IS NOT INITIAL.
    CLEAR gs_1110.
    READ TABLE gt_1110 INTO gs_1110 WITH KEY bukrs = ps_disp-bukrs
                                             belnr = ps_disp-belnr
                                             gjahr = ps_disp-budat+0(4)
                                             buzei = ps_disp-buzei.
    IF sy-subrc = 0.
      ps_disp-status = icon_led_green.
    ENDIF.
  ENDIF.


*-- 지급처리 후 점검
  "펌뱅킹 이체대상 점검
  CLEAR: gs_fbbc, gs_fbfc.
  READ TABLE gt_fbbc INTO gs_fbbc WITH KEY zfb_pay_zuonr = ps_disp-zuonr
  .
  IF sy-subrc = 0.
    ps_disp-status = icon_locked.
    ps_disp-msg    = TEXT-m16. "펌뱅킹 지급처리 진행중인 항목입니다.
  ENDIF.

  "펌뱅킹 해외송금 점검
  READ TABLE gt_fbfc INTO gs_fbfc WITH KEY zfb_pay_zuonr =
  ps_disp-zuonr.
  IF sy-subrc = 0.
    ps_disp-status = icon_locked.
    ps_disp-msg    = TEXT-m16. "펌뱅킹 지급처리 진행중인 항목입니다.
  ENDIF.


  "상태값 INITIAL 여부 점검 후, 상태값 업데이트
  ps_disp-status = COND #( WHEN ps_disp-status IS INITIAL THEN
  icon_led_red ELSE ps_disp-status ).


ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_data_aft
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM get_data_aft .

  SELECT a~*,
         l~name1 AS name1,
         s~txt20 AS txt20,
         t~text1 AS text1,
         b~augbl AS augbl,
         c~zfb_pay_stat,
         d~zfb_pay_stat AS zfb_pay_stat2,
   CASE WHEN a~belnr = a~rebzg
        THEN 'AP'
        ELSE 'CM'   END AS ap_gubun,
   CASE WHEN a~zuonr IS NOT INITIAL
        THEN a~zuonr
        ELSE ' '    END AS zfb_pay_zuonr
    FROM zcfbt1110 AS a LEFT OUTER JOIN bsak_view AS b
                               ON a~bukrs = b~bukrs
                              AND a~belnr = b~belnr
                              AND a~gjahr = b~gjahr
                              AND a~buzei = b~buzei
                       JOIN lfa1 AS l  "구매처
                         ON l~lifnr = a~lifnr
                       LEFT JOIN skat AS s  "계정명
                           ON s~spras = @gs_t001-spras
                          AND s~ktopl = @gs_t001-ktopl "계정과목표
                          AND s~saknr = a~hkont
                       LEFT JOIN t052u AS t
                           ON t~spras = @gs_t001-spras
                          AND t~zterm = a~zterm
                       LEFT OUTER JOIN zcfbt2010 AS c
                                    ON c~zfb_pay_zuonr = a~zuonr
                       LEFT OUTER JOIN zcfbt2020 AS d
                                    ON d~zfb_pay_zuonr = a~zuonr
   WHERE a~bukrs EQ @pa_bukrs
     AND a~kidno IN @so_kidno
     AND a~lifnr IN @so_lifnr
     AND a~zlsch IN @so_zlsch
     AND a~zterm IN @so_zterm
     AND a~blart IN @so_blart
     AND a~budat IN @so_budat
     AND a~belnr IN @so_belnr
    INTO CORRESPONDING FIELDS OF TABLE @gt_disp.

****여기 다시 물어보고 로직 정리 확인!!!STATUS 어떻게 넣으라는거임?????]

*-----------------------------------------------------------------------
*--------*
*  2025.06.25  HRBAK
* 한방 쿼리가 가능할까해서 말씀드렸는데요, 대상으로 추출해야되는 인터널 테이블도 2개라서 한방 쿼리는 안될 것 같고..
*    어짜피 Loop 처리해야되는 거면,  제가 수정하면 될 것 같습니다!!
*    수정하고 막히는 부분 있으면 말씀드릴게요.  큰 문제는 없을 것 같습니다~.
*-----------------------------------------------------------------------
*--------*


*  LOOP AT gt_disp INTO gs_disp.
*IF gs_disp-status = '@06@' AND ( gs_disp-zlsch = 'B' OR gs_disp-zlsch =
*'D' OR gs_disp-zlsch = 'E' OR gs_disp-zlsch = 'T' ) .
*      IF gs_disp-zfb_pay_stat = 'X' OR gs_disp-zfb_pay_stat = 'T' OR
*         gs_disp-zfb_pay_stat = 'V' OR gs_disp-zfb_pay_stat = 'O'.
*        gs_disp-status = '@5B@'.
*      ENDIF.
*      MODIFY gt_disp FROM gs_disp .
*    ENDIF.
*  ENDLOOP.

*******이전 소스  20250620
*  SELECT a~*, l~name1 AS name1, s~txt20 AS txt20, t~text1 AS text1,
*         b~augbl AS augbl,
*     CASE WHEN b~augbl IS NOT INITIAL
*        THEN '@5B@'
*        ELSE '@06@'
*        END  AS status,
*         c~zfb_pay_stat, d~zfb_pay_stat AS fb_pay_stat2,
**        b~zterm , c~zfb_pay_stat, d~zfb_pay_stat AS fb_pay_stat2,
**   CASE WHEN b~augbl IS NOT INITIAL
**        THEN '@5B@'
**        ELSE '@06@' ( CASE WHEN c~fb_pay_stat = 'X' OR c~fb_pay_stat =
*'T' OR c~fb_pay_stat = 'V' OR c~fb_pay_stat = 'O' THEN ( CASE WHEN
*b~zterm = 'B' OR b~zterm = 'C' OR b~zterm = 'E' THEN '@5B@'
**
*WHEN b~zterm = 'T' THEN '@5B@'
**
*ELSE '@06@' END  ) "END AS status  "'@06@'
**        END  AS status,
*
**CASE WHEN c~fb_pay_stat = 'X' OR c~fb_pay_stat = 'T' OR c~fb_pay_stat
*= 'V' OR c~fb_pay_stat = 'O' THEN ( CASE WHEN b~zterm = 'B' OR b~zterm
*= 'C' OR b~zterm = 'E' THEN '@5B@'
**
*WHEN b~zterm = 'T' THEN '@5B@'
**
*ELSE '@06@' END  ) END AS status,
*   CASE WHEN a~belnr = a~rebzg
*        THEN 'AP'
*        ELSE 'CM'   END AS ap_gubun,
*   CASE WHEN a~zuonr IS NOT INITIAL
*        THEN a~zuonr
*        ELSE ' '    END AS zfb_pay_zuonr
*    FROM zcfbt1110 AS a LEFT OUTER JOIN bsak_view AS b
*                               ON a~bukrs = b~bukrs
*                              AND a~belnr = b~belnr
*                              AND a~gjahr = b~gjahr
*                              AND a~buzei = b~buzei
*                       JOIN lfa1 AS l  "구매처
*                         ON l~lifnr = a~lifnr
*                       LEFT JOIN skat AS s  "계정명
*                           ON s~spras = @gs_t001-spras
*                          AND s~ktopl = @gs_t001-ktopl "계정과목표
*                          AND s~saknr = a~hkont
*                       LEFT JOIN t052u AS t
*                           ON t~spras = @gs_t001-spras
*                          AND t~zterm = a~zterm
*                       LEFT OUTER JOIN zcfbt2010 AS c
*                                    ON c~zfb_pay_zuonr = a~zuonr
*                       LEFT OUTER JOIN zcfbt2020 AS d
*                                    ON d~zfb_pay_zuonr = a~zuonr
*   WHERE a~bukrs EQ @pa_bukrs
*     AND a~kidno IN @so_kidno
*     AND a~lifnr IN @so_lifnr
*     AND a~zlsch IN @so_zlsch
*     AND a~zterm IN @so_zterm
*     AND a~blart IN @so_blart
*     AND a~budat IN @so_budat
*     AND a~belnr IN @so_belnr
*INTO TABLE @DATA(lt_data).          "CORRESPONDING FIELDS OF TABLE
*@gt_disp.
*
*  LOOP AT lt_data INTO DATA(ls_data).
*    MOVE-CORRESPONDING ls_data TO gs_disp.
*IF ls_data-status = '@5B@' AND ( ls_data-zterm = 'B' OR ls_data-zterm =
*'D' OR ls_data-zterm = 'E' OR ls_data-zterm = 'T' ) .
*      IF ls_data-zfb_pay_stat = 'X' OR ls_data-zfb_pay_stat = 'T' OR
*         ls_data-zfb_pay_stat = 'V' OR ls_data-zfb_pay_stat = 'O'.
*
**        ls_data-status = '@5B@'.
*        gs_disp-status = '@5B@'.
*      ENDIF.
*
*    ENDIF.
**    MODIFY lt_data FROM ls_data.
*    APPEND gs_disp TO gt_disp .
*  ENDLOOP.
***  SELECT a~*, l~name1 AS name1, s~txt20 AS txt20, t~text1 AS text1,
***   CASE WHEN b~belnr IS INITIAL
***        THEN ( '@06@' )
***        ELSE ( '@5B@' ) END  AS status,
***   CASE WHEN a~belnr = a~rebzg
***        THEN ( 'AP' )
***        ELSE ( 'CM' ) END AS ap_gubun,
***   CASE WHEN a~zuonr IS NOT INITIAL
***        THEN a~zuonr
***        ELSE ( ' ' )    END AS zfb_pay_zuonr
***    FROM zcfbt1110 AS a LEFT OUTER JOIN bsak_view AS b
***                               ON a~bukrs = b~bukrs
***                              AND a~belnr = b~belnr
***                              AND a~gjahr = b~gjahr
***                              AND a~buzei = b~buzei
***                       JOIN lfa1 AS l  "구매처
***                         ON l~lifnr = a~lifnr
***                       LEFT JOIN skat AS s  "계정명
***                           ON s~spras = @gs_t001-spras
***                          AND s~ktopl = @gs_t001-ktopl "계정과목표
***                          AND s~saknr = a~hkont
***                       LEFT JOIN t052u AS t
***                           ON t~spras = @gs_t001-spras
***                          AND t~zterm = a~zterm
***   WHERE a~bukrs EQ @pa_bukrs
***     AND a~kidno IN @so_kidno
***     AND a~lifnr IN @so_lifnr
***     AND a~zlsch IN @so_zlsch
***     AND a~zterm IN @so_zterm
***     AND a~blart IN @so_blart
***     AND a~budat IN @so_budat
***     AND a~belnr IN @so_belnr
***    INTO CORRESPONDING FIELDS OF TABLE @gt_disp.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_evt_user_command_chan
*&---------------------------------------------------------------------*
*& '일괄변경' event user commnad
*&---------------------------------------------------------------------*
FORM on_evt_user_command_chan.

*
  DATA : lv_msg TYPE char255.
  CLEAR: gv_chk, gs_ucomm, gt_ucomm[],
         gv_suc_cnt, gv_err_cnt.

*. 미지정 점검 후,  선택 라인 처리
  PERFORM check_line USING gv_chk.
  CHECK gv_chk IS INITIAL.

  grf_grid->get_grid( )->get_selected_rows( IMPORTING et_index_rows =
  DATA(lt_index) ).
  DELETE lt_index WHERE rowtype IS NOT INITIAL.
  gt_ucomm = VALUE #( FOR ls_row IN lt_index ( VALUE #( gt_disp[ ls_row-index ] OPTIONAL ) ) ).

*. 일괄변경 처리 점검
  PERFORM validation_data_chan USING lt_index  gv_chk.
  CHECK gv_chk IS INITIAL.

*. 스크린 호출
  PERFORM mass_change.

*. BDC 처리
  PERFORM bdc_mass_change USING lt_index.


* 최종 메세지 처리
  CLEAR: lv_msg, gs_chc.

  DATA(lv_tot_cnt) = gv_suc_cnt + gv_err_cnt.
  IF gv_err_cnt IS INITIAL.
    lv_msg = |{ '총: ' && lv_tot_cnt && '건 일괄변경 처리 완료되었습니다.' }|.
    MESSAGE s000 WITH lv_msg.

  ELSE.
    lv_msg = |{ '총: ' && lv_tot_cnt && '건 중 오류: ' &&
                gv_err_cnt && '건 이 발생되었습니다. 상세내역을 확인해주세요.' }|.
    MESSAGE i000 WITH lv_msg.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form validation_chan_data
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM validation_data_chan   USING    pt_rows TYPE lvc_t_row
                                     pv_chk.


*-- 1) 선택된 ROW 에 대해, 공급업체 중복값 제거 처리 후,
*      중복값 제거 기준으로 공급업체가 2개 이상인 경우 에러 처리
  CLEAR gv_lifnr.
  DATA(lt_copy) =  gt_ucomm[].
  SORT lt_copy BY lifnr.
  DELETE ADJACENT DUPLICATES FROM lt_copy COMPARING lifnr.
  IF lines( lt_copy ) > 1.
    pv_chk = zfb01_error.
    MESSAGE i000 WITH TEXT-m10.   "'하나의 공급업체에 대해 변경이 가능합니다.'.
    EXIT.
  ELSEIF lines( lt_copy ) = 1.
    gv_lifnr = lt_copy[ 1 ]-lifnr.
  ENDIF.


*-- 2) 변경 스크린 Input Data 검증
  "  2.1. 지급조건 점검
  IF gs_chc-zterm IS NOT INITIAL.
    SELECT SINGLE zterm INTO @DATA(lv_zterm)
      FROM t052
     WHERE zterm = @gs_chc-zterm.
    IF sy-subrc NE 0.
      pv_chk = zfb01_error.
      MESSAGE i000 WITH TEXT-m20.  "존재하지 않는 지급조건 입니다.
      EXIT.
    ENDIF.
  ENDIF.

  " 2.2. 파트너은행유형 점검
  IF gs_chc-bvtyp IS NOT INITIAL.
    SELECT SINGLE bvtyp INTO @DATA(lv_bvtyp)
      FROM lfbk
     WHERE lifnr = @gv_lifnr
       AND bvtyp = @gs_chc-bvtyp.

    IF sy-subrc NE 0.
      pv_chk = zfb01_error.
      MESSAGE i000 WITH TEXT-m21.  "해당 구매처마스터에 등록되지 않은 계좌ID 입니다.
      EXIT.
    ENDIF.
  ENDIF.


  " 2.3. 가상계좌 점검
  IF gs_chc-xref3 IS NOT INITIAL.
    "은행키 점검
    SELECT SINGLE bankl INTO @DATA(lv_bankl)
      FROM bnka
     WHERE banks = @gs_t001-land1
       AND bankl = @gs_chc-xref3+0(3).
    IF sy-subrc NE 0.
      pv_chk = zfb01_error.
      MESSAGE i000 WITH TEXT-m22.  "입력된 가상계좌정보의 은행키 정보를 찾을 수 없습니다.
      EXIT.
    ENDIF.

    "참조키3 입력 시, 지급조건 추가 검증
    IF gs_chc-zterm NE 'D000'.
      pv_chk = zfb01_error.
      MESSAGE i000 WITH TEXT-m23.
      "참조키3(가상계좌번호) 입력 시 지급조건은 'D000'이 지정되어야 합니다.
      EXIT.
    ENDIF.

  ELSE.
    "참조키3 미입력 시, 지급조건 추가 검증
    IF gs_chc-zterm EQ 'D000'.
      pv_chk = zfb01_error.
      MESSAGE i000 WITH TEXT-m24.
      "가상계좌 지급조건은 참조키3(가상계좌번호)가 입력되어야 합니다.
      EXIT.
    ENDIF.
  ENDIF.



*-- 3) 일괄변경 대상 점검
*.
  DATA: ls_disp TYPE ts_disp.
  DATA: lv_zfbzuonr TYPE zcefb_pay_zuonr,
        lv_err_cnt  TYPE i.

  DATA(lv_lines) = lines( pt_rows ).

*.
  LOOP AT pt_rows INTO DATA(ls_row).

    CLEAR ls_disp.
    ls_disp = gt_disp[ ls_row-index ].

    "1> 상태별 점검
    CASE ls_disp-status.
      WHEN '@5B@'.  "ICON_LED_GREEN
        pv_chk = zfb01_error.
        ls_disp-msg    = TEXT-m08.
        "선택된 항목 중 지급확정된 항목이 포함되어 있습니다.
        MODIFY gt_disp FROM ls_disp INDEX ls_row-index TRANSPORTING
        status msg.
        lv_err_cnt += 1.

      WHEN '@06@'.  "ICON_LOCKED
        pv_chk = zfb01_error.
        ls_disp-msg    = TEXT-m16.
        "펌뱅킹 지급처리 진행중인 항목입니다.
        MODIFY gt_disp FROM ls_disp INDEX ls_row-index TRANSPORTING
        status msg.
        lv_err_cnt += 1.

      WHEN OTHERS.
    ENDCASE.

    "2> 송장참조 점검
    PERFORM set_rebzg USING ls_disp.
    "이벤트 처리 검증값 업데이트
    MODIFY gt_disp FROM ls_disp INDEX ls_row-index TRANSPORTING ap_gubun
    zfb_pay_zuonr.


    IF ls_disp-ap_gubun = gc_cm.
*-- 송장참조에 대한 지급대상전표 포함 여부 점검
      DATA(lt_ap) = gt_ucomm[].
      DELETE lt_ap WHERE ap_gubun = gc_cm.

      DATA(lt_cm) = gt_ucomm[].
      DELETE lt_cm WHERE ap_gubun = gc_ap.
      DELETE ADJACENT DUPLICATES FROM lt_cm COMPARING zfb_pay_zuonr.

      "개별지급 점검
      READ TABLE lt_ap INTO DATA(ls_ap) WITH KEY zfb_pay_zuonr =
      ls_disp-zfb_pay_zuonr.
      IF sy-subrc NE 0.
        pv_chk = zfb01_error.
        ls_disp-status = icon_incomplete.
        ls_disp-msg    = TEXT-m19.
        "지급대상이 되는 전표번호가 포함되지 않았습니다.
        MODIFY gt_disp FROM ls_disp INDEX ls_row-index TRANSPORTING
        status msg.
        lv_err_cnt += 1.
      ENDIF.
    ENDIF.

  ENDLOOP.

*.  ALV REFRESH 처리
  CHECK pv_chk IS NOT INITIAL.
  DATA(lv_message) = '총: ' && lv_lines && '건 중 ' && lv_err_cnt &&
                     '건의 오류가 발생했습니다 상세내역을 확인하세요'.
  MESSAGE i000 DISPLAY LIKE zfb01_e WITH lv_message.
  grf_grid->get_grid( )->refresh_table_display( ).



ENDFORM.
*&---------------------------------------------------------------------*
*& Form bdc_mass_change
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> LT_INDEX
*&---------------------------------------------------------------------*
FORM bdc_mass_change  USING  pt_rows TYPE lvc_t_row.

*. Index 저장
  PERFORM set_ucomm_index USING pt_rows.


*. BDC 처리
  PERFORM bdc_chg_ap.  "AP미결항목 및 Credit Memo
  PERFORM bdc_chg_dr.  "차변미결항목(지급방법 E)


*.  ALV REFRESH 처리
  grf_grid->get_grid( )->refresh_table_display( ).


ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_evt_user_command_call
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM on_evt_user_command_call .

*.
  DATA: lv_idx        TYPE sy-tabix.
  DATA: ls_body       TYPE zcl_ca_if_log=>ts_vanacct,
        ls_return     TYPE zccas_if_return,
        ls_api_result TYPE zcl_ca_if_log=>ts_acct_return.
  DATA: lv_suc_cnt TYPE i,
        lv_err_cnt TYPE i.
  DATA: lv_trxamt     TYPE char13.


*.
  CLEAR: gv_chk, gs_ucomm, gt_ucomm[].

*. 미지정 점검 후,  선택 라인 처리
  PERFORM check_line USING gv_chk.
  CHECK gv_chk IS INITIAL.

  grf_grid->get_grid( )->get_selected_rows( IMPORTING et_index_rows = DATA(lt_index) ).
  DELETE lt_index WHERE rowtype IS NOT INITIAL.
  gt_ucomm = VALUE #( FOR ls_row IN lt_index ( VALUE #( gt_disp[ ls_row-index ] OPTIONAL ) ) ).

*. 예금주명 조회요청 대상 점검
  PERFORM validation_data_call USING gv_chk.
  CHECK gv_chk IS INITIAL.


** API 호출 방식으로 변경
  LOOP AT gt_ucomm INTO DATA(ls_data).

    "원화예금주 조회 API 요청구성
    CLEAR: ls_body, ls_return, ls_api_result, lv_trxamt.
    lv_trxamt = ZCL_CA_GRID_TOOL=>conv_cur_amt_to_extr( iv_cur_amount = ls_data-dmbtr
                                                          iv_currency   = ls_data-waers ).
    CONDENSE lv_trxamt NO-GAPS.

    ls_body = VALUE #( channel      = gv_channel       "CELLTRION
                       corp_biz_no  = gv_bizno              "2148671641
                       bankcd       = ls_data-bankl
                       acctno       = ls_data-zfb_bankn
                       outbankcd    = ''
                       trxamt       = lv_trxamt ).

    call function 'ZCFB_SEND_ACCTHOLDER_REQUEST'
      EXPORTING
        iv_ifid       = 'IF_FB_001'
        is_body       = ls_body
      IMPORTING
        es_return     = ls_return
        es_api_result = ls_api_result.


    "예금주조회 결과 ALV 반영
    LOOP AT gt_disp INTO DATA(ls_disp)
      WHERE banks     EQ ls_data-banks
        AND bankl     EQ ls_data-bankl
        AND zfb_bankn EQ ls_data-zfb_bankn.

      CLEAR lv_idx.
      lv_idx = sy-tabix.

      IF ls_api_result-bankrespcode ='0000'.
        ls_disp-depositor = ls_api_result-depositor.
        ls_disp-msg       = TEXT-m03.  "예금주명 조회요청이 성공하였습니다.
        lv_suc_cnt        += 1.
      ELSE.
        ls_disp-msg       = TEXT-m04.  "예금주명 조회요청이 실패하였습니다.
        lv_err_cnt        += 1.
      ENDIF.

      "상태값 처리
      PERFORM set_status_bfe USING ls_disp.

      MODIFY gt_disp FROM ls_disp INDEX lv_idx.
    ENDLOOP.

  ENDLOOP.



  DATA(lv_tot_cnt) = lv_suc_cnt + lv_err_cnt.
  DATA(lv_text) = |{ '총 요청건수(' && lv_tot_cnt && '건) 중 (' &&
                     lv_suc_cnt &&
                     '건)의 예금주 조회결과가 반영되었습니다.' }|.
  MESSAGE s000 WITH lv_text.

  grf_grid->get_grid( )->refresh_table_display( ).

ENDFORM.
*&---------------------------------------------------------------------*
*& Form validation_data_call
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> GV_CHK
*&---------------------------------------------------------------------*
FORM validation_data_call  USING    pv_chk.

*. 예금주조회 미대상 삭제처리
  DELETE gt_ucomm WHERE banks     NE gs_t001-land1.

  SORT gt_ucomm BY bankl zfb_bankn.
  DELETE ADJACENT DUPLICATES FROM gt_ucomm
        COMPARING bankl zfb_bankn.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_evt_user_command_allw
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM on_evt_user_command_allw .

*
  DATA : lv_msg TYPE char255.
  CLEAR: gv_chk, gs_ucomm, gt_ucomm[],
         gv_suc_cnt, gv_err_cnt.

*. 미지정 점검 후,  선택 라인 처리
  PERFORM check_line USING gv_chk.
  CHECK gv_chk IS INITIAL.

  grf_grid->get_grid( )->get_selected_rows( IMPORTING et_index_rows =
  DATA(lt_index) ).
  DELETE lt_index WHERE rowtype IS NOT INITIAL.
  gt_ucomm = VALUE #( FOR ls_row IN lt_index ( VALUE #( gt_disp[
  ls_row-index ] OPTIONAL ) ) ).

*. 지급확정 처리 점검
  PERFORM validation_data_allw USING lt_index  gv_chk.
  CHECK gv_chk IS INITIAL.

*. 스크린 호출
  PERFORM set_payment.
  CHECK gv_chk IS INITIAL.

*. 지급확정 처리
  PERFORM lock_program.
  CHECK gv_chk IS INITIAL.

  PERFORM bdc_document_allw   USING  lt_index.
  PERFORM unlock_program.


* 최종 메세지 처리
  CLEAR lv_msg.
  DATA(lv_tot_cnt) = gv_suc_cnt + gv_err_cnt.
  IF gv_err_cnt IS INITIAL.
    lv_msg = |{ '총: ' && lv_tot_cnt && '건 지급확정 완료되었습니다.' }|.
    MESSAGE s000 WITH lv_msg.

  ELSE.
    lv_msg = |{ '총: ' && lv_tot_cnt && '건 중 오류: ' &&
                gv_err_cnt && '건 이 발생되었습니다. 상세내역을 확인해주세요.' }|.
    MESSAGE i000 WITH lv_msg.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form validation_data_allw
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> GV_CHK
*&---------------------------------------------------------------------*
FORM validation_data_allw   USING    pt_rows TYPE lvc_t_row
                                     pv_chk.

*-- 송장참조에 대한 지급대상전표 포함 여부 점검
  DATA(lt_ap) = gt_ucomm[].
  DELETE lt_ap WHERE ap_gubun = gc_cm.

  DATA(lt_cm) = gt_ucomm[].
  DELETE lt_cm WHERE ap_gubun = gc_ap.
  DELETE ADJACENT DUPLICATES FROM lt_cm COMPARING zfb_pay_zuonr.


*-- 지급확정 대상 점검
  DATA: ls_disp TYPE ts_disp.
  DATA: lv_zfbzuonr TYPE zcefb_pay_zuonr,
        lv_err_cnt  TYPE i.
  DATA: lt_coll TYPE tt_coll,
        ls_coll TYPE ts_coll.

  DATA(lv_lines) = lines( pt_rows ).

*.
  LOOP AT pt_rows INTO DATA(ls_row).

    ls_disp = gt_disp[ ls_row-index ].

    "송장참조 점검
    IF ls_disp-ap_gubun = gc_cm.
      READ TABLE lt_ap INTO DATA(ls_ap) WITH KEY zfb_pay_zuonr =
      ls_disp-zfb_pay_zuonr.
      IF sy-subrc NE 0.
        pv_chk = zfb01_error.
        ls_disp-status = icon_incomplete.
        ls_disp-msg    = TEXT-m19.
        "지급대상이 되는 전표번호가 포함되지 않았습니다.
        lv_err_cnt += 1.
      ENDIF.
    ENDIF.


    " 상태별 점검
    CASE ls_disp-status.
      WHEN '@MG@'.  "ICON_NO_STATUS'
        pv_chk = zfb01_error.
        ls_disp-msg    = TEXT-m07.
        "선택된 항목 중 지급확정 처리할 수 없는 항목이 포함되어 있습니다.
        lv_err_cnt += 1.

      WHEN '@OJ@'.  "ICON_STATUS_CRITICAL
        pv_chk = zfb01_error.
        ls_disp-msg    = TEXT-m07.
        "선택된 항목 중 지급확정 처리할 수 없는 항목이 포함되어 있습니다.
        lv_err_cnt += 1.

      WHEN '@5B@'.  "ICON_LED_GREEN
        pv_chk = zfb01_error.
        ls_disp-msg    = TEXT-m08.
        "선택된 항목 중 지급확정된 항목이 포함되어 있습니다.
        lv_err_cnt += 1.

      WHEN '@06@'.  "ICON_LOCKED
        pv_chk = zfb01_error.
        ls_disp-msg    = TEXT-m16.
        "펌뱅킹 지급처리 진행중인 항목입니다.
        lv_err_cnt += 1.

      WHEN OTHERS.
        "- 원화이체 검증
        CASE: LS_DISP-WAERS.
          WHEN: 'KRW'.
              "1차: 통화검증
              IF ls_disp-waers <> gs_t001-waers.
                pv_chk         = zfb01_error.
                ls_disp-status = icon_incomplete.
                ls_disp-msg    = TEXT-m25.
                "지급방법과 통화키가 불일치합니다.
                lv_err_cnt += 1.

                "2차: 예금주조회 여부 검증
              ELSE.
                IF ls_disp-depositor IS INITIAL.
                  pv_chk = zfb01_error.
                  ls_disp-status = icon_incomplete.
                  ls_disp-msg    = TEXT-m18.
                  "예금주명 조회요청이 선행되어야 합니다.
                  lv_err_cnt += 1.
                ENDIF.
              ENDIF.


          WHEN OTHERS.
              "- 해외송금 검증
              "1차: 통화검증
              IF ls_disp-waers = gs_t001-waers.
                pv_chk         = zfb01_error.
                ls_disp-status = icon_incomplete.
                ls_disp-msg    = TEXT-m25.
                "지급방법과 통화키가 불일치합니다.
                lv_err_cnt += 1.
              ENDIF.
        ENDCASE.





**        "- 원화이체 검증
**        IF ls_disp-zlsch = zfb01_A OR
**           ls_disp-zlsch = zfb01_T OR
**           ls_disp-zlsch = zfb01_e.
**
**          "1차: 통화검증
**          IF ls_disp-waers <> gs_t001-waers.
**            pv_chk         = zfb01_error.
**            ls_disp-status = icon_incomplete.
**            ls_disp-msg    = TEXT-m25.
**            "지급방법과 통화키가 불일치합니다.
**            lv_err_cnt += 1.
**
**            "2차: 예금주조회 여부 검증
**          ELSE.
**            IF ls_disp-depositor IS INITIAL.
**              pv_chk = zfb01_error.
**              ls_disp-status = icon_incomplete.
**              ls_disp-msg    = TEXT-m18.
**              "예금주명 조회요청이 선행되어야 합니다.
**              lv_err_cnt += 1.
**            ENDIF.
**          ENDIF.
**
**          "- 해외송금 검증
**        ELSEIF ls_disp-zlsch = zfb01_F.
**
**          "1차: 통화검증
**          IF ls_disp-waers = gs_t001-waers.
**            pv_chk         = zfb01_error.
**            ls_disp-status = icon_incomplete.
**            ls_disp-msg    = TEXT-m25.
**            "지급방법과 통화키가 불일치합니다.
**            lv_err_cnt += 1.
**          ENDIF.
**
**        ENDIF.

    ENDCASE.

    "- 상태값 최종 반영
    MODIFY gt_disp FROM ls_disp INDEX ls_row-index TRANSPORTING status
    msg.

    "- 지급검증 Key 별 Collect 처리
    MOVE-CORRESPONDING ls_disp TO ls_coll.
    ls_coll-tot_cnt = 1.
    COLLECT ls_coll INTO lt_coll.

    CLEAR: ls_disp, ls_coll.


  ENDLOOP.

*-- 지급확정 대상 재점검
  LOOP AT pt_rows INTO ls_row.

    CLEAR: ls_disp, ls_coll.
    ls_disp = gt_disp[ ls_row-index ].

    READ TABLE lt_coll INTO ls_coll WITH KEY zfb_pay_zuonr =
    ls_disp-zfb_pay_zuonr.
    IF sy-subrc = 0.

*     -- 지급대상 항목의 금액이 0 또는 0보다 작은 경우 에러 처리
      IF ls_coll-wrbtr =< 0.
        pv_chk         = zfb01_error.
        ls_disp-status = icon_incomplete.
        ls_disp-msg    = TEXT-m26.
        "해당 거래처의 지급항목의 금액이 마이너스 입니다.
        lv_err_cnt += 1.

        MODIFY gt_disp FROM ls_disp INDEX ls_row-index TRANSPORTING
        status msg.

*     -- 지급대상 항목의 금액검증에 이상이 없는 경우,
*        합산지급 및 수기지급 대상의 차변미결 항목에 AP지급 대상의 송장참조를 지정한다.
      ELSE.
*        IF .
*
*        ENDIF.
      ENDIF.
    ENDIF.

  ENDLOOP.


*.  ALV REFRESH 처리
  grf_grid->get_grid( )->refresh_table_display( ).


*.  최종 Vlidation 결과 메세지 처리
  CHECK pv_chk IS NOT INITIAL.

  "동일건으로 중복 점검 대상으로 카운팅 처리 반영
  IF lv_err_cnt > lv_lines.
    lv_err_cnt = lv_lines.
  ENDIF.

  DATA(lv_message) = '총: ' && lv_lines && '건 중 ' && lv_err_cnt &&
                     '건의 오류가 발생했습니다 상세내역을 확인하세요'.
  MESSAGE i000 WITH lv_message.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_evt_user_command_rejc
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM on_evt_user_command_rejc .

*
  DATA : lv_msg TYPE char255.
  CLEAR: gv_chk, gs_ucomm, gt_ucomm[],
         gv_suc_cnt, gv_err_cnt.

*. 미지정 점검 후,  선택 라인 처리
  PERFORM check_line USING gv_chk.
  CHECK gv_chk IS INITIAL.

  grf_grid->get_grid( )->get_selected_rows( IMPORTING et_index_rows =
  DATA(lt_index) ).
  DELETE lt_index WHERE rowtype IS NOT INITIAL.
  gt_ucomm = VALUE #( FOR ls_row IN lt_index ( VALUE #( gt_disp[
  ls_row-index ] OPTIONAL ) ) ).

*. 지급확정취소  처리 점검
  PERFORM validation_data_rejc USING lt_index  gv_chk.
  CHECK gv_chk IS INITIAL.

*. BDC: 지급확정취소
  PERFORM lock_program.
  CHECK gv_chk IS INITIAL.

  PERFORM bdc_document_lock USING  lt_index.
  PERFORM unlock_program.


* 최종 메세지 처리
  CLEAR lv_msg.
  DATA(lv_tot_cnt) = gv_suc_cnt + gv_err_cnt.
  IF gv_err_cnt IS INITIAL.
    lv_msg = |{ '총: ' && lv_tot_cnt && '건 지급확정 취소 완료되었습니다.' }|.
    MESSAGE s000 WITH lv_msg.

  ELSE.
    lv_msg = |{ '총: ' && lv_tot_cnt && '건 중 오류: ' &&
                gv_err_cnt && '건 이 발생되었습니다. 상세내역을 확인해주세요.' }|.
    MESSAGE i000 WITH lv_msg.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_gv_dtype
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM set_gv_dtype .

*.
  CALL FUNCTION 'SLS_MISC_GET_USER_DATE_FORMAT'
    IMPORTING
      p_date_format                  = gv_dtype
    EXCEPTIONS
      error_reading_user_master      = 1
      error_reading_date_format_text = 2
      OTHERS                         = 3.
  IF sy-subrc <> 0.
* Implement suitable error handling here
  ENDIF.

  REPLACE 'YYYY' IN gv_dtype WITH '____'.
  REPLACE 'MM'   IN gv_dtype WITH '__'.
  REPLACE 'DD'   IN gv_dtype WITH '__'.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_gr_zfbstat
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM set_gr_zfbstat .

  CLEAR gr_zfbstat.
  APPEND VALUE #( sign = 'I' option = 'EQ' low = 'X' ) TO gr_zfbstat.
  APPEND VALUE #( sign = 'I' option = 'EQ' low = 'T' ) TO gr_zfbstat.
  APPEND VALUE #( sign = 'I' option = 'EQ' low = 'V' ) TO gr_zfbstat.
  APPEND VALUE #( sign = 'I' option = 'EQ' low = 'O' ) TO gr_zfbstat.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form validation_data_rejc2
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> LT_INDEX
*&      --> GV_CHK
*&---------------------------------------------------------------------*
FORM validation_data_rejc   USING    pt_rows TYPE lvc_t_row
                                     pv_chk.


*-- 송장참조에 대한 지급대상전표 포함 여부 점검
  DATA(lt_ap) = gt_ucomm[].
  DELETE lt_ap WHERE ap_gubun = gc_cm.

  DATA(lt_cm) = gt_ucomm[].
  DELETE lt_cm WHERE ap_gubun = gc_ap.
  DELETE ADJACENT DUPLICATES FROM lt_cm COMPARING zfb_pay_zuonr.


*-- 지급확정 취소 대상 점검
  DATA: ls_disp TYPE ts_disp.
  DATA: lv_zfbzuonr TYPE zcefb_pay_zuonr,
        lv_err_cnt  TYPE i.

  DATA(lv_lines) = lines( pt_rows ).

*.
  LOOP AT pt_rows INTO DATA(ls_row).

    CLEAR ls_disp.
    ls_disp = gt_disp[ ls_row-index ].

    "0> 송장참조 점검
    IF ls_disp-ap_gubun = gc_cm.
      READ TABLE lt_ap INTO DATA(ls_ap) WITH KEY zfb_pay_zuonr =
      ls_disp-zfb_pay_zuonr.
      IF sy-subrc NE 0.
        pv_chk = zfb01_error.
        ls_disp-status = icon_incomplete.
        ls_disp-msg    = TEXT-m19.
        "지급대상이 되는 전표번호가 포함되지 않았습니다.
        lv_err_cnt += 1.
      ENDIF.
    ENDIF.

    "1> 지급확정 테이블 점검
    SELECT SINGLE * INTO @DATA(ls_1110)
      FROM zcfbt1110
     WHERE bukrs = @pa_bukrs
       AND gjahr = @ls_disp-gjahr
       AND belnr = @ls_disp-belnr
       AND buzei = @ls_disp-buzei.

    IF sy-subrc <> 0.
      pv_chk = zfb01_error.
      ls_disp-status = icon_incomplete.
      ls_disp-msg    = TEXT-m06.
      "선택된 항목 중 지급확정 대상이 아닌 항목이 포함되어 있습니다.
      lv_err_cnt += 1.

    ELSE.
      "2> 원화지급이체 대상 점검
      SELECT SINGLE * INTO @DATA(ls_2010)
        FROM zcfbt2010
       WHERE bukrs = @pa_bukrs
         AND zfb_pay_zuonr EQ @ls_1110-zuonr
         AND zfb_pay_stat  IN @gr_zfbstat.

      IF sy-subrc = 0.
        pv_chk = zfb01_error.
        ls_disp-status = icon_incomplete.
        ls_disp-msg    = TEXT-m15.
        "선택된 항목 중 펌뱅킹 이체대상이 포함되어 있습니다.
        lv_err_cnt += 1.
      ENDIF.

      "3> 해외송금이체 대상 점검
      SELECT SINGLE * INTO @DATA(ls_2020)
        FROM zcfbt2020
       WHERE bukrs = @pa_bukrs
         AND zfb_pay_zuonr EQ @ls_1110-zuonr
         AND zfb_pay_stat  IN @gr_zfbstat.

      IF sy-subrc = 0.
        pv_chk = zfb01_error.
        ls_disp-status = icon_incomplete.
        ls_disp-msg    = TEXT-m15.
        "선택된 항목 중 펌뱅킹 이체대상이 포함되어 있습니다.
        lv_err_cnt += 1.
      ENDIF.
    ENDIF.

    "4> 지급반제 여부 점검
    SELECT SINGLE * INTO @DATA(ls_bsak)
      FROM bsak
     WHERE bukrs = @pa_bukrs
       AND gjahr = @ls_disp-gjahr
       AND belnr = @ls_disp-belnr
       AND buzei = @ls_disp-buzei.

    IF sy-subrc = 0.
      pv_chk = zfb01_error.
      ls_disp-status = icon_incomplete.
      ls_disp-msg    = TEXT-m05.
      "선택된 항목 중 지급이 완료된 항목이 포함되어 있습니다.
      lv_err_cnt += 1.
    ENDIF.

    "
    MODIFY gt_disp FROM ls_disp INDEX ls_row-index TRANSPORTING status
    msg.

  ENDLOOP.


*.  ALV REFRESH 처리
  grf_grid->get_grid( )->refresh_table_display( ).


*.  Validation 최종 결과 메세지 처리
  CHECK pv_chk IS NOT INITIAL.
  DATA(lv_message) = '총: ' && lv_lines && '건 중 ' && lv_err_cnt &&
                     '건의 오류가 발생했습니다 상세내역을 확인하세요'.
  MESSAGE i000 DISPLAY LIKE zfb01_e WITH lv_message.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_zcfbt2010
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM get_zcfbt2010  USING  pt_temp  TYPE tt_disp.

*.
  CLEAR gt_fbbc.

  SELECT c~zfb_pay_stat,
         b~*
    FROM @pt_temp AS a INNER JOIN zcfbt2011 AS b
                               ON a~bukrs = b~bukrs
                              AND a~belnr = b~belnr
                              AND a~gjahr = b~gjahr
                              AND a~buzei = b~buzei
                       LEFT OUTER JOIN zcfbt2010 AS c
                                    ON c~zfb_pay_zuonr = b~zfb_pay_zuonr
   WHERE b~bukrs        EQ @pa_bukrs
     AND c~zfb_pay_stat IN @gr_zfbstat
   ORDER BY b~zfb_pay_zuonr
    INTO CORRESPONDING FIELDS OF TABLE  @gt_fbbc.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_zcfbt2020
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM get_zcfbt2020  USING  pt_temp  TYPE tt_disp.

*.
  CLEAR gt_fbfc.

  SELECT c~zfb_pay_stat,
         b~*
    FROM @pt_temp AS a INNER JOIN zcfbt2021 AS b
                               ON a~bukrs = b~bukrs
                              AND a~belnr = b~belnr
                              AND a~gjahr = b~gjahr
                              AND a~buzei = b~buzei
                       LEFT OUTER JOIN zcfbt2020 AS c
                                    ON c~zfb_pay_zuonr = b~zfb_pay_zuonr
   WHERE b~bukrs        EQ @pa_bukrs
     AND c~zfb_pay_stat IN @gr_zfbstat
   ORDER BY b~zfb_pay_zuonr
    INTO CORRESPONDING FIELDS OF TABLE  @gt_fbfc.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_zcfbt1110
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> GT_TEMP
*&---------------------------------------------------------------------*
FORM get_zcfbt1110  USING  pt_temp  TYPE tt_disp.

*.
  CLEAR gt_1110.

  SELECT b~*
    FROM @pt_temp AS a INNER JOIN zcfbt1110 AS b
                               ON a~bukrs = b~bukrs
                              AND a~belnr = b~belnr
                              AND a~gjahr = b~gjahr
                              AND a~buzei = b~buzei
   WHERE b~bukrs        EQ @pa_bukrs
    INTO CORRESPONDING FIELDS OF TABLE  @gt_1110.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_rebzg
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> GS_DISP
*&---------------------------------------------------------------------*
FORM set_rebzg  USING    ps_disp  TYPE ts_disp.

*.
  DATA ls_disp TYPE ts_disp.

*. 사용자가 - '일괄 변경' 처리 한경우, 변경값의 지급방법으로 점검이 되도록 처리
  IF gs_chc-zterm IS NOT INITIAL.
    SELECT SINGLE zlsch INTO @DATA(lv_zlsch)
      FROM t052
     WHERE zterm = @gs_chc-zterm.
    IF sy-subrc = 0.
      ps_disp-zlsch = lv_zlsch.
    ENDIF.
  ENDIF.


*.
  "일괄지급 : 법인카드의 경우, 거래처 && 계좌번호 && 지급참조 기준으로 합산하여 지급
  IF ps_disp-zlsch = 'F'.
    PERFORM set_rebzg_col USING ps_disp.

    "개별지급
  ELSE.
    PERFORM set_rebzg_inv USING ps_disp.
  ENDIF.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_chg_rebzg
*&---------------------------------------------------------------------*
*& BDC 처리완료된 지급대상 AP 전표의 송장참조 전표에 대해 추가 BDC 수행
*&---------------------------------------------------------------------*
FORM set_chg_rebzg  USING ps_disp TYPE ts_disp.

*. 지급전표 변경 BDC 성공인 경우에만 수행
  CHECK ps_disp-status = '@0Q@'.  "icon_change_text

*.
  DATA: ls_disp     TYPE ts_disp,
        lv_idx      TYPE lvc_index,
        lv_chk,
        lv_msg(200) TYPE c.


*. 변경된 지급대상 전표번호에 해당하는 Credit Memo에 대해 처리
  LOOP AT gt_cmidx INTO gs_cmidx
    WHERE zfb_pay_zuonr = ps_disp-zfb_pay_zuonr.

    "Index 지정
    CLEAR: lv_idx, lv_chk, ls_disp.
    lv_idx = sy-tabix.

    ls_disp = gt_disp[ gs_cmidx-index ].

    "Credit Memo 전표 변경 처리(FI_ITEMS_MASS_CHANGE)
    PERFORM fi_item_mass_change_cm USING ps_disp
                                         ls_disp
                                         lv_chk
                                         lv_msg.

    "처리 결과 성공인 경우 AP 지급전표 기준으로 Credit Memo 지급정보 지정
    IF lv_chk = zfb01_success.
      ls_disp-status    = ps_disp-status. "icon
      ls_disp-msg       = ps_disp-msg.

      ls_disp-zlsch     = ps_disp-zlsch.  "지급방법
      ls_disp-zterm     = ps_disp-zterm.  "지급조건
      ls_disp-text1     = ps_disp-text1.  "지급조건명
      ls_disp-netdt     = ps_disp-netdt.  "만기일
      ls_disp-bvtyp     = ps_disp-bvtyp.  "파트너은행유형
      ls_disp-banks     = ps_disp-banks.  "은행국가키
      ls_disp-bankl     = ps_disp-bankl.  "입금은행
      ls_disp-banka     = ps_disp-banka.  "은행명
      ls_disp-bankn     = ps_disp-bankn.  "계좌번호
      ls_disp-bkref     = ps_disp-bkref.  "계좌참조사항
      ls_disp-zfb_bankn = ps_disp-zfb_bankn. "입금계좌
      ls_disp-koinh     = ps_disp-koinh.  "예금주

      gv_suc_cnt += 1.

    ELSE.
      ls_disp-status    = '@02@'.  "ICON_INCOMPLETE
      ls_disp-msg       = lv_msg.

      gv_err_cnt += 1.

    ENDIF.

    "-- 상태값 처리
    PERFORM set_status_bfe USING ls_disp.

    MODIFY gt_disp FROM ls_disp INDEX gs_cmidx-index.


    "Credit Memo 중복반영 금지 및 검증 처리
    " -> 처리된 cmidx 값은 삭제 후 clidx(closing Index)에 적재
    DELETE gt_cmidx INDEX lv_idx.
    APPEND gs_cmidx TO    gt_clidx.

  ENDLOOP.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form bdc_mass_change_cm
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> ps_ap  : AP 지급대상 전표
*&      --> gs_cm  : Credit Memo 전표
*&      --> LV_CHK
*&---------------------------------------------------------------------*
FORM bdc_mass_change_cm  USING    ps_ap  TYPE ts_disp
                                  ps_cm  TYPE ts_disp
                                  pv_chk.

*.
  DATA: lv_bdc_mode LIKE rfpdo-allgazmd.

*.
  lv_bdc_mode = zfb01_n.
  CLEAR : gt_bdcdata, gt_bdcdata[], gt_msgtab, gt_msgtab[].


*- 화면 : 0102
  PERFORM dynpro USING:   'X'   'SAPMF05L'                  '0102',
                          ' '   'BDC_OKCODE'                '/00',
                          ' '   'RF05L-BELNR'                ps_cm-belnr
                          ,
                          ' '   'RF05L-BUKRS'                pa_bukrs,
                          ' '   'RF05L-GJAHR'
                          ps_cm-budat(4),
                          ' '   'RF05L-BUZEI'                ps_cm-buzei
                          ,
                          ' '   'RF05L-XKKRE'                abap_true.


*- 화면 : 0302
  PERFORM dynpro USING:   'X'   'SAPMF05L'                  '0302',
                          ' '   'BDC_OKCODE'                '=ZK'.
  "지급조건
  IF ps_ap-zterm IS NOT INITIAL.
    "Credit Memo인 경우, AP 전표의 지급방법으로 지정
    PERFORM dynpro USING: ' '   'BSEG-zlsch'                 ps_ap-zlsch
    .
  ENDIF.

  "지급기산일(지급기산일을 입력한 경우, 해당 일자를 지급예정일로 활용 -> 일수는 제거함)
  IF gs_chc-zfbdt IS NOT INITIAL.
    PERFORM dynpro USING: ' '   'BSEG-ZFBDT'                 ps_ap-zfbdt
    ,
                          ' '   'BSEG-ZBD1T'                 ' '.
  ENDIF.


*- 화면 : 1302
  PERFORM dynpro USING:   'X'   'SAPMF05L'                  '1302',
                          ' '   'BDC_OKCODE'                '=ENTR'.

*- 화면 : 0302
  PERFORM dynpro USING: 'X'   'SAPMF05L'                  '0302',
                        ' '   'BDC_OKCODE'                '=AE'.


  CALL TRANSACTION 'FB09'  USING gt_bdcdata
                           UPDATE   'S'
                           MODE     lv_bdc_mode
                           MESSAGES INTO gt_msgtab.

  READ TABLE gt_msgtab WITH KEY msgid = 'F5' msgtyp = 'S' msgnr = '300'.
  IF sy-subrc = 0.   "성공인 경우
    pv_chk = zfb01_success.
    PERFORM make_message CHANGING ps_cm-msg.

  ELSE.
    READ TABLE gt_msgtab WITH KEY msgid = 'F5' msgtyp = 'S' msgnr =
    '303'.
    IF sy-subrc = 0.   "성공인 경우
      pv_chk = zfb01_success.
      PERFORM make_message CHANGING ps_cm-msg.

    ELSE.
      READ TABLE gt_msgtab WITH KEY msgtyp = zfb01_error.
      IF sy-subrc = 0.
        pv_chk = zfb01_error.
        PERFORM make_message CHANGING ps_cm-msg.

      ENDIF.
    ENDIF.
  ENDIF.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form fi_item_mass_change_cm
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> ps_ap  : AP 지급대상 전표
*&      --> gs_cm  : Credit Memo 전표
*&      --> LV_CHK
*&---------------------------------------------------------------------*
FORM fi_item_mass_change_cm  USING   ps_ap  TYPE ts_disp
                                     ps_cm  TYPE ts_disp
                                     pv_chk
                                     pv_msg TYPE char200.

*.
  DATA: ls_bseg   TYPE bseg,
        ls_ap     TYPE bseg,
        lt_buztab	TYPE tpit_t_buztab,
        lt_fldtab	TYPE tpit_t_fname,
        lt_errtab	TYPE tpit_t_errdoc.

  CLEAR: lt_buztab[], lt_fldtab[], lt_errtab[],
         ls_bseg, ls_ap.


*. 값을 변경할 전표 품목 정보
  SELECT
    bukrs, belnr, gjahr, buzei,
    koart, umskz, bschl, mwart, mwskz
  FROM bseg
  WHERE bukrs EQ @ps_cm-bukrs
    AND belnr EQ @ps_cm-belnr
    AND gjahr EQ @ps_cm-gjahr
    AND buzei EQ @ps_cm-buzei
  INTO CORRESPONDING FIELDS OF TABLE @lt_buztab.

  IF sy-subrc EQ 0.
    SELECT SINGLE * INTO CORRESPONDING FIELDS OF @ls_ap
      FROM bseg
     WHERE bukrs EQ @ps_ap-bukrs
       AND belnr EQ @ps_ap-belnr
       AND gjahr EQ @ps_ap-gjahr
       AND buzei EQ @ps_ap-buzei.
  ELSE.
    EXIT.
  ENDIF.


*. 변경 대상 필드 지정 & 변경값 지정
  CASE ps_cm-bschl.
    WHEN '21'.
      lt_fldtab = VALUE #( ( fname = 'ZLSPR' aenkz = 'X' )
                           ( fname = 'ZFBDT' aenkz = 'X' )
                           ( fname = 'ZBD1T' aenkz = 'X' ) ).

      ls_bseg-zlsch = ls_ap-zlsch.
      ls_bseg-zfbdt = ls_ap-netdt.
      ls_bseg-zbd1t = ' '.

    WHEN OTHERS.
      lt_fldtab = VALUE #( ( fname = 'ZLSPR' aenkz = 'X' )
                           ( fname = 'ZFBDT' aenkz = 'X' ) ).

      ls_bseg-zlsch = ls_ap-zlsch.
      ls_bseg-zfbdt = ls_ap-zfbdt.

  ENDCASE.


*.
  CALL FUNCTION 'FI_ITEMS_MASS_CHANGE'
    EXPORTING
      s_bseg     = ls_bseg
    IMPORTING
      errtab     = lt_errtab[]
    TABLES
      it_buztab  = lt_buztab
      it_fldtab  = lt_fldtab
    EXCEPTIONS
      bdc_errors = 1
      OTHERS     = 2.

  IF sy-subrc NE 0.
    IF lt_errtab[] IS NOT INITIAL.
      PERFORM make_change_message USING    lt_errtab[]
                                  CHANGING pv_chk
                                           pv_msg.
    ENDIF.

  ELSE.
    pv_chk = zfb01_success.

  ENDIF.





ENDFORM.
*&---------------------------------------------------------------------*
*& Form make_change_message
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> LT_ERRTAB[]
*&      <-- PS_CM_MSG
*&---------------------------------------------------------------------*
FORM make_change_message  USING    pt_errtab TYPE tpit_t_errdoc
                          CHANGING pv_chk
                                   pv_msg.


  READ TABLE pt_errtab INTO DATA(ls_errtab) INDEX 1.

  IF ls_errtab-err-msgtyp EQ zfb01_error.
    pv_chk = zfb01_error.

    CALL FUNCTION 'MESSAGE_TEXT_BUILD'
      EXPORTING
        msgid               = ls_errtab-err-msgid
        msgnr               = ls_errtab-err-msgnr
        msgv1               = ls_errtab-err-msgv1
        msgv2               = ls_errtab-err-msgv2
        msgv3               = ls_errtab-err-msgv3
        msgv4               = ls_errtab-err-msgv4
      IMPORTING
        message_text_output = pv_msg.

  ELSE.
    pv_chk = zfb01_success.

  ENDIF.




ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_allw_rebzg
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> LS_DISP
*&---------------------------------------------------------------------*
FORM set_allw_rebzg  USING    ps_disp TYPE ts_disp.

*. 지급전표 지급확정 BDC 성공인 경우에만 수행
  CHECK ps_disp-status = '@5B@'.  "ICON_LED_GREEN


*.
  DATA: ls_disp     TYPE ts_disp,
        lv_idx      TYPE lvc_index,
        lv_chk,
        lv_msg(200) TYPE c.


*. 변경된 지급대상 전표번호에 해당하는 Credit Memo에 대해 처리
  LOOP AT gt_cmidx INTO gs_cmidx
    WHERE zfb_pay_zuonr = ps_disp-zfb_pay_zuonr.

    "Index 지정
    CLEAR: lv_idx, lv_chk, ls_disp.
    lv_idx = sy-tabix.

    ls_disp = gt_disp[ gs_cmidx-index ].

    "Credit Memo 지급확정 처리 (FI_ITEMS_MASS_CHANGE)
    PERFORM fi_item_mass_allow_cm USING  ps_disp
                                         ls_disp
                                         lv_chk
                                         lv_msg.

    "-- 처리 결과 성공
    IF lv_chk = zfb01_success.
      "Insert 처리 데이터 구성
      ls_disp-zlspr     = ps_disp-zlspr.  "지급보류
      ls_disp-kidno     = ps_disp-kidno.  "지급참조(집행예정일)
      ls_disp-zuonr     = ps_disp-zuonr.  "지정

      "Insert 지급확정(Credit Memo)
      TRY.
          INSERT zcfbt1110 FROM @( VALUE #( BASE CORRESPONDING #( ls_disp
          )
                                                                 bukrs =
pa_bukrs
                                                                 gjahr =
ls_disp-budat(4)
                                                                 wrbtr =
                                                                 abs(
ls_disp-wrbtr )
                                                                 dmbtr =
                                                                 abs(
ls_disp-dmbtr )
                                                                 erdat =
sy-datum
                                                                 erzet =
sy-uzeit
                                                                 ernam =
sy-uname ) ).
        CATCH cx_root.
          DATA(lv_error) = zfb01_error.
      ENDTRY.

      IF lv_error IS INITIAL.
        COMMIT WORK.
        ls_disp-status = icon_led_green.
        ls_disp-msg = TEXT-m13.  "지급확정이 정상적으로 처리되었습니다.
        gv_suc_cnt += 1.

      ELSE.
        ROLLBACK WORK.
        ls_disp-status = icon_incomplete.
        ls_disp-msg = TEXT-m14.  "지급확정 DB Insert Error(시스템관리자에게 문의하세요).
        gv_err_cnt += 1.

      ENDIF.

      "-- 처리 결과 실패
    ELSE.
      ls_disp-status    = '@02@'.  "ICON_INCOMPLETE
      ls_disp-msg       = lv_msg.

      gv_err_cnt += 1.

    ENDIF.

    "결과 ALV 업데이트
    MODIFY gt_disp FROM ls_disp INDEX gs_cmidx-index.


    "Credit Memo 중복반영 금지 및 검증 처리
    " -> 처리된 cmidx 값은 삭제 후 clidx(closing Index)에 적재
    DELETE gt_cmidx INDEX lv_idx.
    APPEND gs_cmidx TO    gt_clidx.

  ENDLOOP.



ENDFORM.
*&---------------------------------------------------------------------*
*& Form mass_change_allw
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> PS_DISP
*&      --> GS_DISP
*&      --> LV_CHK
*&      --> LV_MSG
*&---------------------------------------------------------------------*
FORM mass_change_allw  USING   ps_ap  TYPE ts_disp
                               ps_cm  TYPE ts_disp
                               pv_chk
                               pv_msg TYPE char200.

*.
  DATA: ls_bseg   TYPE bseg,
        ls_ap     TYPE bseg,
        lt_buztab	TYPE tpit_t_buztab,
        lt_fldtab	TYPE tpit_t_fname,
        lt_errtab	TYPE tpit_t_errdoc.

  CLEAR: lt_buztab[], lt_fldtab[], lt_errtab[],
         ls_bseg, ls_ap.


*. 값을 변경할 전표 품목 정보
  SELECT
    bukrs, belnr, gjahr, buzei,
    koart, umskz, bschl, mwart, mwskz
  FROM bseg
  WHERE bukrs EQ @ps_cm-bukrs
    AND belnr EQ @ps_cm-belnr
    AND gjahr EQ @ps_cm-gjahr
    AND buzei EQ @ps_cm-buzei
  INTO CORRESPONDING FIELDS OF TABLE @lt_buztab.

  IF sy-subrc EQ 0.
    SELECT SINGLE * INTO CORRESPONDING FIELDS OF @ls_ap
      FROM bseg
     WHERE bukrs EQ @ps_ap-bukrs
       AND belnr EQ @ps_ap-belnr
       AND gjahr EQ @ps_ap-gjahr
       AND buzei EQ @ps_ap-buzei.
  ELSE.
    EXIT.
  ENDIF.


*. 변경 대상 필드 지정 & 변경값 지정
  lt_fldtab = VALUE #( ( fname = 'ZLSPR' aenkz = 'X' )     "지급보류
                       ( fname = 'ZUONR' aenkz = 'X' ) ).  "지정

  ls_bseg-zlspr = ''.
  ls_bseg-zuonr = COND #( WHEN ps_ap-zlsch = 'B' OR ps_ap-zlsch = 'D' OR
  ps_ap-zlsch = 'T' OR
                               ps_ap-zlsch = 'E'
                               "추가검증[지급조건 추가] : mass_change_allw
                               THEN ps_ap-zlsch && ps_ap-belnr &&
                               ps_ap-budat(4) && ps_ap-buzei
                           WHEN ps_ap-zlsch = 'F'
                               THEN ps_ap-zlsch && ps_ap-kidno+2(6) &&
                               ps_ap-lifnr && ps_ap-bvtyp
                           ELSE ps_ap-zuonr ).

*.
  CALL FUNCTION 'FI_ITEMS_MASS_CHANGE'
    EXPORTING
      s_bseg     = ls_bseg
    IMPORTING
      errtab     = lt_errtab[]
    TABLES
      it_buztab  = lt_buztab
      it_fldtab  = lt_fldtab
    EXCEPTIONS
      bdc_errors = 1
      OTHERS     = 2.

  IF lt_errtab[] IS NOT INITIAL.
    pv_chk = zfb01_error.
    PERFORM make_change_message USING    lt_errtab[]
                                CHANGING pv_chk
                                         pv_msg.
  ELSE.
    pv_chk = zfb01_success.
  ENDIF.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form bdc_document_allw
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> LT_INDEX
*&---------------------------------------------------------------------*
FORM bdc_document_allw  USING    pt_rows TYPE lvc_t_row.

*. Index 저장
  PERFORM set_ucomm_index USING pt_rows.

*.
  PERFORM bdc_allw_ap.
  PERFORM bdc_allw_dr.

*.
  grf_grid->get_grid( )->refresh_table_display( ).


ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_ucomm_index
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> PT_ROW
*&---------------------------------------------------------------------*
FORM set_ucomm_index  USING    pt_rows TYPE lvc_t_row.

*.
  DATA: ls_disp TYPE ts_disp,
        lv_idx  TYPE lvc_s_row-index.

  CLEAR: gt_apidx, gt_cmidx, gt_clidx, gt_dridx, gt_exidx,
         gs_apidx, gs_cmidx, gs_clidx, gs_dridx, gt_exidx.

*.
  LOOP AT pt_rows INTO DATA(ls_row).
    CLEAR ls_disp.
    ls_disp = gt_disp[ ls_row-index ].

    CASE ls_disp-ap_gubun.
        "AP항목(지급대상)
      WHEN gc_ap.
        MOVE-CORRESPONDING ls_row  TO gs_apidx.
        MOVE-CORRESPONDING ls_disp TO gs_apidx.
        APPEND gs_apidx TO gt_apidx.

        "Credit Memo
      WHEN gc_cm.
        MOVE-CORRESPONDING ls_row  TO gs_cmidx.
        MOVE-CORRESPONDING ls_disp TO gs_cmidx.
        APPEND gs_cmidx TO gt_cmidx.

        "차변 미결항목
      WHEN gc_dr.
        MOVE-CORRESPONDING ls_row  TO gs_dridx.
        MOVE-CORRESPONDING ls_disp TO gs_dridx.
        APPEND gs_dridx TO gt_dridx.


        "예외항목
      WHEN gc_ex.
        MOVE-CORRESPONDING ls_row  TO gs_exidx.
        MOVE-CORRESPONDING ls_disp TO gs_exidx.
        APPEND gs_exidx TO gt_exidx.
      WHEN OTHERS.
    ENDCASE.

  ENDLOOP.


*. AP항목을 기준으로 사용자가 누락한 Credit Memo 추가
  LOOP AT gt_apidx INTO gs_apidx.

    LOOP AT gt_disp INTO ls_disp
      WHERE ap_gubun      = gc_cm
        AND zfb_pay_zuonr = gs_apidx-zfb_pay_zuonr.

      "Index 지정
      CLEAR: lv_idx, gs_cmidx.
      lv_idx = sy-tabix.

      "사용자가 지정하지 않은 Credit Memo 항목 추가
      READ TABLE gt_cmidx INTO gs_cmidx WITH KEY index = lv_idx.
      IF sy-subrc NE 0.
        gs_cmidx-index = lv_idx.
        MOVE-CORRESPONDING ls_disp TO gs_cmidx.
        APPEND gs_cmidx TO gt_cmidx.
      ENDIF.
    ENDLOOP.

  ENDLOOP.

*.
  SORT gt_cmidx BY zfb_pay_zuonr index.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form fi_item_mass_allow_cm
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> ps_ap  : AP 지급대상 전표
*&      --> gs_cm  : Credit Memo 전표
*&      --> LV_CHK
*&      --> LV_MSG
*&---------------------------------------------------------------------*
FORM fi_item_mass_allow_cm  USING    ps_ap  TYPE ts_disp
                                     ps_cm  TYPE ts_disp
                                     pv_chk
                                     pv_msg TYPE char200.


*.
  DATA: ls_bseg   TYPE bseg,
        ls_ap     TYPE bseg,
        lt_buztab	TYPE tpit_t_buztab,
        lt_fldtab	TYPE tpit_t_fname,
        lt_errtab	TYPE tpit_t_errdoc.

  CLEAR: lt_buztab[], lt_fldtab[], lt_errtab[],
         ls_bseg, ls_ap.


*. 값을 변경할 전표 품목 정보
  SELECT
    bukrs, belnr, gjahr, buzei,
    koart, umskz, bschl, mwart, mwskz
  FROM bseg
  WHERE bukrs EQ @ps_cm-bukrs
    AND belnr EQ @ps_cm-belnr
    AND gjahr EQ @ps_cm-gjahr
    AND buzei EQ @ps_cm-buzei
  INTO CORRESPONDING FIELDS OF TABLE @lt_buztab.

  IF sy-subrc EQ 0.
    SELECT SINGLE * INTO CORRESPONDING FIELDS OF @ls_ap
      FROM bseg
     WHERE bukrs EQ @ps_ap-bukrs
       AND belnr EQ @ps_ap-belnr
       AND gjahr EQ @ps_ap-gjahr
       AND buzei EQ @ps_ap-buzei.
  ELSE.
    EXIT.
  ENDIF.



*. 변경 대상 필드 지정 & 변경값 지정
  lt_fldtab = VALUE #( ( fname = 'ZLSPR' aenkz = 'X' )     "지급보류
                       ( fname = 'ZUONR' aenkz = 'X' ) ).  "지정

  ls_bseg-zlspr = ''.
  ls_bseg-zuonr = ps_ap-zfb_pay_zuonr.
**  ls_bseg-zuonr = COND #( WHEN ps_ap-zlsch = 'B' OR ps_ap-zlsch = 'D'
*OR ps_ap-zlsch = 'T'
**                               THEN ps_ap-zlsch && ps_ap-belnr &&
*ps_ap-budat(4) && ps_ap-buzei
**                           WHEN ps_ap-zlsch = 'E'
**                               THEN ps_ap-zlsch && ps_ap-kidno+2(6) &&
*ps_ap-lifnr && ps_ap-bvtyp
**                           WHEN ps_ap-zlsch = 'G' OR ps_ap-zlsch = 'H'
**                               THEN ps_ap-zlsch && ps_ap-kidno &&
*ps_ap-lifnr
**                           ELSE ps_ap-zuonr ).

*.
  CALL FUNCTION 'FI_ITEMS_MASS_CHANGE'
    EXPORTING
      s_bseg     = ls_bseg
    IMPORTING
      errtab     = lt_errtab[]
    TABLES
      it_buztab  = lt_buztab
      it_fldtab  = lt_fldtab
    EXCEPTIONS
      bdc_errors = 1
      OTHERS     = 2.

  IF sy-subrc NE 0.
    IF lt_errtab[] IS NOT INITIAL.
      PERFORM make_change_message USING    lt_errtab[]
                                  CHANGING pv_chk
                                           pv_msg.
    ENDIF.

  ELSE.
    pv_chk = zfb01_success.

  ENDIF.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_rejc_rebzg
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> LS_DISP
*&---------------------------------------------------------------------*
FORM set_rejc_rebzg  USING    ps_disp  TYPE ts_disp.

*. 지급전표 지급확정 BDC 성공인 경우에만 수행
  CHECK ps_disp-status = '@5C@'.  "ICON_LED_RED


*.
  DATA: ls_disp     TYPE ts_disp,
        lv_idx      TYPE lvc_index,
        lv_chk,
        lv_msg(200) TYPE c.


*. 변경된 지급대상 전표번호에 해당하는 Credit Memo에 대해 처리
  LOOP AT gt_cmidx INTO gs_cmidx
    WHERE zfb_pay_zuonr = ps_disp-zfb_pay_zuonr.

    "Index 지정
    CLEAR: lv_idx, lv_chk, ls_disp.
    lv_idx = sy-tabix.

    ls_disp = gt_disp[ gs_cmidx-index ].

    "Credit Memo 지급확정 처리 (FI_ITEMS_MASS_CHANGE)
    PERFORM fi_item_mass_rejc_cm  USING  ps_disp
                                         ls_disp
                                         lv_chk
                                         lv_msg.

    "-- 처리 결과 성공
    IF lv_chk = zfb01_success.
      "Insert 처리 데이터 구성
      ls_disp-zlspr     = ps_disp-zlspr.  "지급보류
      ls_disp-kidno     = ps_disp-kidno.  "지급참조(집행예정일)
      ls_disp-zuonr     = ps_disp-zuonr.  "지정

      "zcfbt1110 테이블 DELETE 처리(Credit Memo)
      DELETE FROM zcfbt1110 WHERE bukrs = pa_bukrs
                             AND belnr = ls_disp-belnr
                             AND gjahr = ls_disp-gjahr
                             AND buzei = ls_disp-buzei.

      IF  sy-subrc = 0.
        ls_disp-status = icon_led_red.
        ls_disp-msg = '지급확정이 취소되었습니다.'.
        gv_suc_cnt += 1.

      ELSE.
        ls_disp-status = icon_incomplete.
        ls_disp-msg = '지급확정 데이터 삭제에 실패했습니다. 시스템관리자에게 문의해주세요.'.
        gv_err_cnt += 1.

      ENDIF.

      "-- 처리 결과 실패
    ELSE.
      ls_disp-status    = '@02@'.  "ICON_INCOMPLETE
      ls_disp-msg       = lv_msg.

      gv_err_cnt += 1.

    ENDIF.

    "결과 ALV 업데이트
    MODIFY gt_disp FROM ls_disp INDEX gs_cmidx-index.


    "Credit Memo 중복반영 금지 및 검증 처리
    " -> 처리된 cmidx 값은 삭제 후 clidx(closing Index)에 적재
    DELETE gt_cmidx INDEX lv_idx.
    APPEND gs_cmidx TO    gt_clidx.

  ENDLOOP.






ENDFORM.
*&---------------------------------------------------------------------*
*& Form fi_item_mass_rejc_cm
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> PS_DISP
*&      --> LS_DISP
*&      --> LV_CHK
*&      --> LV_MSG
*&---------------------------------------------------------------------*
FORM fi_item_mass_rejc_cm  USING    ps_ap  TYPE ts_disp
                                    ps_cm  TYPE ts_disp
                                    pv_chk
                                    pv_msg TYPE char200.

*.
  DATA: ls_bseg   TYPE bseg,
        ls_ap     TYPE bseg,
        lt_buztab	TYPE tpit_t_buztab,
        lt_fldtab	TYPE tpit_t_fname,
        lt_errtab	TYPE tpit_t_errdoc.

  CLEAR: lt_buztab[], lt_fldtab[], lt_errtab[],
         ls_bseg, ls_ap.


*. 값을 변경할 전표 품목 정보
  SELECT
    bukrs, belnr, gjahr, buzei,
    koart, umskz, bschl, mwart, mwskz
  FROM bseg
  WHERE bukrs EQ @ps_cm-bukrs
    AND belnr EQ @ps_cm-belnr
    AND gjahr EQ @ps_cm-gjahr
    AND buzei EQ @ps_cm-buzei
  INTO CORRESPONDING FIELDS OF TABLE @lt_buztab.

  IF sy-subrc EQ 0.
    SELECT SINGLE * INTO CORRESPONDING FIELDS OF @ls_ap
      FROM bseg
     WHERE bukrs EQ @ps_ap-bukrs
       AND belnr EQ @ps_ap-belnr
       AND gjahr EQ @ps_ap-gjahr
       AND buzei EQ @ps_ap-buzei.
  ELSE.
    EXIT.
  ENDIF.


*. 변경 대상 필드 지정 & 변경값 지정
  lt_fldtab = VALUE #( ( fname = 'ZLSPR' aenkz = 'X' )     "지급보류
                       ( fname = 'ZUONR' aenkz = 'X' ) ).  "지정

  ls_bseg-zlspr = ps_ap-zlspr.
  ls_bseg-zuonr = ps_ap-zuonr.

*.
  CALL FUNCTION 'FI_ITEMS_MASS_CHANGE'
    EXPORTING
      s_bseg     = ls_bseg
    IMPORTING
      errtab     = lt_errtab[]
    TABLES
      it_buztab  = lt_buztab
      it_fldtab  = lt_fldtab
    EXCEPTIONS
      bdc_errors = 1
      OTHERS     = 2.

  IF sy-subrc NE 0.
    IF lt_errtab[] IS NOT INITIAL.
      PERFORM make_change_message USING    lt_errtab[]
                                  CHANGING pv_chk
                                           pv_msg.
    ENDIF.

  ELSE.
    pv_chk = zfb01_success.

  ENDIF.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_rebzg_fb_inv
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> PS_DISP
*&---------------------------------------------------------------------*
FORM set_rebzg_fb_inv  USING    ps_disp  TYPE ts_disp.

  DATA: ls_disp TYPE ts_disp.

  "-- 지급대상
  IF ps_disp-bschl = '31' AND
     ( ps_disp-rebzg IS INITIAL OR ( ps_disp-belnr = ps_disp-rebzg AND
                                     ps_disp-gjahr = ps_disp-rebzj AND
                                     ps_disp-rebzz = ps_disp-rebzz ) ).
    "AP 항목에 대한 지정 처리
    ps_disp-ap_gubun      = gc_ap.
    ps_disp-zfb_pay_zuonr = |{ ps_disp-zlsch && ps_disp-belnr &&
                               ps_disp-gjahr && ps_disp-buzei }|.

    ps_disp-rebzg = ps_disp-belnr.
    ps_disp-rebzj = ps_disp-budat+0(4).
    ps_disp-rebzz = ps_disp-buzei.




    "--- 송장참조에 해당 하는 값으로 지정 처리
  ELSE.
    CLEAR ls_disp.
    READ TABLE gt_disp INTO ls_disp WITH KEY bukrs = ps_disp-bukrs
                                             belnr = ps_disp-rebzg
                                             gjahr = ps_disp-rebzj
                                             buzei = ps_disp-rebzz.

    IF sy-subrc = 0.
      ps_disp-ap_gubun      = gc_cm.
      ps_disp-zfb_pay_zuonr = |{ ls_disp-zlsch && ls_disp-belnr &&
                                 ls_disp-gjahr && ls_disp-buzei }|.

      ps_disp-zlsch     = ls_disp-zlsch.  "지급방법
      ps_disp-zterm     = ls_disp-zterm.  "지급조건
      ps_disp-text1     = ls_disp-text1.  "지급조건명
      ps_disp-netdt     = ls_disp-netdt.  "만기일
      ps_disp-bvtyp     = ls_disp-bvtyp.  "파트너은행유형
      ps_disp-banks     = ls_disp-banks.  "은행국가키
      ps_disp-bankl     = ls_disp-bankl.  "입금은행
      ps_disp-banka     = ls_disp-banka.  "은행명
      ps_disp-bankn     = ls_disp-bankn.  "계좌번호
      ps_disp-bkref     = ls_disp-bkref.  "계좌참조사항
      ps_disp-zfb_bankn = ls_disp-zfb_bankn. "입금계좌
      ps_disp-koinh     = ls_disp-koinh.  "예금주
      ps_disp-depositor = ls_disp-depositor.  "예금주명 조회


    ELSE.
      ps_disp-ap_gubun      = gc_ex.

    ENDIF.

  ENDIF.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_rebzg_fb_col
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> PS_DISP
*&---------------------------------------------------------------------*
FORM set_rebzg_fb_col  USING    ps_disp  TYPE ts_disp.

*.
  DATA: ls_disp  TYPE ts_disp,
        lv_lifnr TYPE lifnr.

*. 공통 정보
  lv_lifnr              = |{ ps_disp-lifnr ALPHA = OUT }|.
  ps_disp-zfb_pay_zuonr = ps_disp-zlsch && lv_lifnr && ps_disp-bvtyp.



*. 지급대상
*  임직원 지급의 경우, K-acct 상에서 발생되는 차변에 대한 미결대상을
*  지정한 후, 지급확정 단계에서 Validaiion 검증 진행
  IF ps_disp-rebzg IS INITIAL.
    CASE ps_disp-shkzg.
        "AP 항목에 대한 지정 처리
      WHEN zfb01_h.
        ps_disp-ap_gubun      = gc_ap.

        ps_disp-rebzg     = ps_disp-belnr.
        ps_disp-rebzj     = ps_disp-budat+0(4).
        ps_disp-rebzz     = ps_disp-buzei.

        "차변 미결항목 지정 처리
      WHEN zfb01_s.
        ps_disp-ap_gubun      = gc_dr.   "차변미결

        "차변 미결항목인 경우, 해당 공급업체의 AP미결항목의 지급대상 정보를 지정함
        CLEAR ls_disp.
        READ TABLE gt_disp INTO ls_disp WITH KEY bukrs = ps_disp-bukrs
                                                 lifnr = ps_disp-lifnr
                                                 zlsch = ps_disp-zlsch
                                                 bschl = '31'
                                                 bvtyp = ps_disp-bvtyp.

        IF sy-subrc = 0.
          ps_disp-rebzg     = ls_disp-belnr.
          ps_disp-rebzj     = ls_disp-budat+0(4).
          ps_disp-rebzz     = ls_disp-buzei.

          ps_disp-kidno     = ls_disp-kidno.
          ps_disp-zlsch     = ls_disp-zlsch.      "지급방법
          ps_disp-zterm     = ls_disp-zterm.      "지급조건
          ps_disp-text1     = ls_disp-text1.      "지급조건명
          ps_disp-netdt     = ls_disp-netdt.      "만기일
          ps_disp-bvtyp     = ls_disp-bvtyp.      "파트너은행유형
          ps_disp-banks     = ls_disp-banks.      "은행국가키
          ps_disp-bankl     = ls_disp-bankl.      "입금은행
          ps_disp-banka     = ls_disp-banka.      "은행명
          ps_disp-bankn     = ls_disp-bankn.      "계좌번호
          ps_disp-bkref     = ls_disp-bkref.      "계좌참조사항
          ps_disp-zfb_bankn = ls_disp-zfb_bankn.  "입금계좌
          ps_disp-koinh     = ls_disp-koinh.      "예금주
          ps_disp-depositor = ls_disp-depositor.  "예금주명 조회

          "지급대상 미결항목이 없을 경우,
        ELSE.
          ps_disp-status = icon_no_status.
          ps_disp-msg    = TEXT-m01.
        ENDIF.

    ENDCASE.

* -- 송장참조에 해당 하는 값으로 지정 처리
  ELSE.
    CLEAR ls_disp.
    READ TABLE gt_disp INTO ls_disp WITH KEY bukrs = ps_disp-bukrs
                                             belnr = ps_disp-rebzg
                                             gjahr = ps_disp-rebzj
                                             buzei = ps_disp-rebzz.

    IF sy-subrc = 0.
      ps_disp-ap_gubun  = COND #( WHEN ps_disp-bschl = '21' THEN gc_dr
                                  ELSE gc_cm ).

      ps_disp-kidno     = ls_disp-kidno.      "집행예정일
      ps_disp-zlsch     = ls_disp-zlsch.      "지급방법
      ps_disp-zterm     = ls_disp-zterm.      "지급조건
      ps_disp-text1     = ls_disp-text1.      "지급조건명
      ps_disp-netdt     = ls_disp-netdt.      "만기일
      ps_disp-bvtyp     = ls_disp-bvtyp.      "파트너은행유형
      ps_disp-banks     = ls_disp-banks.      "은행국가키
      ps_disp-bankl     = ls_disp-bankl.      "입금은행
      ps_disp-banka     = ls_disp-banka.      "은행명
      ps_disp-bankn     = ls_disp-bankn.      "계좌번호
      ps_disp-bkref     = ls_disp-bkref.      "계좌참조사항
      ps_disp-zfb_bankn = ls_disp-zfb_bankn.  "입금계좌
      ps_disp-koinh     = ls_disp-koinh.      "예금주
      ps_disp-depositor = ls_disp-depositor.  "예금주명 조회
    ENDIF.

  ENDIF.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_rebzg_manual
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> PS_DISP
*&---------------------------------------------------------------------*
FORM set_rebzg_manual  USING    ps_disp  TYPE ts_disp.



*.
  DATA: ls_disp  TYPE ts_disp,
        lv_lifnr TYPE lifnr.


  "-- 지급대상
  IF ps_disp-bschl = '31' AND ps_disp-rebzg IS INITIAL.
    "AP 항목에 대한 지정 처리
    ps_disp-ap_gubun      = gc_ap.
    ps_disp-zfb_pay_zuonr = |{ ps_disp-zlsch && ps_disp-belnr &&
                               ps_disp-gjahr && ps_disp-buzei }|.

    ps_disp-rebzg = ps_disp-belnr.
    ps_disp-rebzj = ps_disp-budat+0(4).
    ps_disp-rebzz = ps_disp-buzei.




    "--- 송장참조에 해당 하는 값으로 지정 처리
  ELSE.
    CLEAR ls_disp.
    READ TABLE gt_disp INTO ls_disp WITH KEY bukrs = ps_disp-bukrs
                                             belnr = ps_disp-rebzg
                                             gjahr = ps_disp-rebzj
                                             buzei = ps_disp-rebzz.

    IF sy-subrc = 0.
      ps_disp-ap_gubun      = gc_cm.
      ps_disp-zfb_pay_zuonr = |{ ls_disp-zlsch && ls_disp-belnr &&
                                 ls_disp-gjahr && ls_disp-buzei }|.

      ps_disp-zlsch     = ls_disp-zlsch.  "지급방법
      ps_disp-zterm     = ls_disp-zterm.  "지급조건
      ps_disp-text1     = ls_disp-text1.  "지급조건명
      ps_disp-netdt     = ls_disp-netdt.  "만기일


    ELSE.
      ps_disp-ap_gubun      = gc_ex.

    ENDIF.

  ENDIF.

**  추가점검[지급방법 추가] :set_rebzg_manual
**
***-- 공통 정보
**  lv_lifnr              = |{ ps_disp-lifnr ALPHA = OUT }|.
**  ps_disp-zfb_pay_zuonr = ps_disp-zlsch && lv_lifnr.
**
**
*** -- 지급대상
**  IF ps_disp-rebzg IS INITIAL.
**    "차/대변 구분
**    CASE ps_disp-shkzg.
**      WHEN zfb01_h.
**        ps_disp-ap_gubun  = gc_ap.
**
**        ps_disp-rebzg     = ps_disp-belnr.
**        ps_disp-rebzj     = ps_disp-budat+0(4).
**        ps_disp-rebzz     = ps_disp-buzei.
**
**      WHEN zfb01_s.
**        ps_disp-ap_gubun  = gc_dr.
**
**    ENDCASE.
**
*** -- 송장참조에 해당 하는 값으로 지정 처리
**  ELSE.
**    CLEAR ls_disp.
**    READ TABLE gt_disp INTO ls_disp WITH KEY bukrs = ps_disp-bukrs
**                                             belnr = ps_disp-rebzg
**                                             gjahr = ps_disp-rebzj
**                                             buzei = ps_disp-rebzz.
**
**    IF sy-subrc = 0.
**      ps_disp-ap_gubun      = gc_cm.
**
**      ps_disp-zlsch         = ls_disp-zlsch.  "지급방법
**      ps_disp-zterm         = ls_disp-zterm.  "지급조건
**      ps_disp-text1         = ls_disp-text1.  "지급조건명
**      ps_disp-netdt         = ls_disp-netdt.  "만기일
**    ENDIF.
**
**  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form unlock_program
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM unlock_program .


  ZCL_CA_UTIL=>process_lock( iv_mode = zca01_d
                                    iv_job = |{ sy-cprog }_{ COND #(
                                    WHEN pa_bukrs IS INITIAL THEN '@@'
                                    ELSE pa_bukrs ) }| ).


ENDFORM.
*&---------------------------------------------------------------------*
*& Form bdc_chg_ap
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM bdc_chg_ap .

*.
  DATA: lv_bdc_mode LIKE rfpdo-allgazmd.
  DATA: ls_disp     TYPE ts_disp.

*.  BDC 처리
  "AP 지급대상에 해당하는 항목에 대해서만 1차 BDC 처리
  "Credit Memo 는 BDC 처리 후, 관련 송장참조번호로 2차 전표변경 처리 및 ALV 업데이트 처리
  "  set_mass_chg -> set_chg_rebzg
  lv_bdc_mode = zfb01_n.

  LOOP AT gt_apidx INTO gs_apidx.

    CLEAR ls_disp.
    ls_disp = gt_disp[ gs_apidx-index ].

    CLEAR : gt_bdcdata, gt_bdcdata[], gt_msgtab, gt_msgtab[].

*- 화면 : 0102
    PERFORM dynpro USING:   'X'   'SAPMF05L'                  '0102',
                            ' '   'BDC_OKCODE'                '/00',
                            ' '   'RF05L-BELNR'
                            ls_disp-belnr,
                            ' '   'RF05L-BUKRS'                pa_bukrs,
                            ' '   'RF05L-GJAHR'
                            ls_disp-budat(4),
                            ' '   'RF05L-BUZEI'
                            ls_disp-buzei,
                            ' '   'RF05L-XKKRE'                abap_true
                            .


*- 화면 : 0302
    PERFORM dynpro USING:   'X'   'SAPMF05L'                  '0302',
                            ' '   'BDC_OKCODE'                '=ZK'.
    "지급조건
    IF gs_chc-zterm IS NOT INITIAL.
      PERFORM dynpro USING: ' '   'BSEG-ZTERM'
      gs_chc-zterm.

      ls_disp-zterm  = gs_chc-zterm.
    ENDIF.

    "지급기산일(지급기산일을 입력한 경우, 해당 일자를 지급예정일로 활용 -> 일수는 제거함)
    IF gs_chc-zfbdt IS NOT INITIAL.
      PERFORM dynpro USING: ' '   'BSEG-ZFBDT'
      gs_chc-zfbdt,
                            ' '   'BSEG-ZBD1T'                 ' '.

      ls_disp-zfbdt  = gs_chc-zfbdt.
    ENDIF.


*- 화면 : 1302
    PERFORM dynpro USING:   'X'   'SAPMF05L'                  '1302',
                            ' '   'BDC_OKCODE'                '=ENTR'.

    "파트너은행유형
    IF gs_chc-bvtyp IS NOT INITIAL.
      PERFORM dynpro USING: ' '   'BSEG-BVTYP'
      gs_chc-bvtyp.

      ls_disp-bvtyp  = gs_chc-bvtyp.
    ENDIF.

    "참조키3(가상계좌 정보)
    "  참조키3의 경우, 입력값 그대로 처리(공란일 경우 공란으로 지정되도록)
    PERFORM dynpro USING: ' '   'BSEG-XREF3'
    gs_chc-xref3.
    ls_disp-xref3  = gs_chc-xref3.


*- 화면 : 0302
    PERFORM dynpro USING: 'X'   'SAPMF05L'                  '0302',
                          ' '   'BDC_OKCODE'                '=AE'.


    CALL TRANSACTION 'FB09'  USING gt_bdcdata
                             UPDATE   'S'
                             MODE     lv_bdc_mode
                             MESSAGES INTO gt_msgtab.

    READ TABLE gt_msgtab WITH KEY msgid = 'F5' msgtyp = 'S' msgnr =
    '300'.
    IF sy-subrc = 0.   "성공인 경우

      ls_disp-status = icon_change_text.
      PERFORM make_message CHANGING ls_disp-msg.
      gv_suc_cnt += 1.

    ELSE.
      READ TABLE gt_msgtab WITH KEY msgid = 'F5' msgtyp = 'S' msgnr =
      '303'.
      IF sy-subrc = 0.   "성공인 경우
        ls_disp-status = icon_change_text.
        PERFORM make_message CHANGING ls_disp-msg.
        gv_suc_cnt += 1.

      ELSE.
        READ TABLE gt_msgtab WITH KEY msgtyp = zfb01_error.
        IF sy-subrc = 0.

          PERFORM make_message CHANGING ls_disp-msg.
          ls_disp-status = icon_incomplete.
          gv_err_cnt += 1.

        ENDIF.
      ENDIF.

    ENDIF.

    "-- 일괄변경 추가 처리
    PERFORM set_mass_chg  USING    gc_ap
                          CHANGING ls_disp.

    "-- 상태값 처리
    PERFORM set_status_bfe USING ls_disp.

    MODIFY gt_disp FROM ls_disp INDEX gs_apidx-index.


  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form bdc_chg_dr
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM bdc_chg_dr .

*.
  DATA: lv_bdc_mode LIKE rfpdo-allgazmd.
  DATA: ls_disp     TYPE ts_disp.

*.  BDC 처리
  "차변 미결항목에 대한 처리
  lv_bdc_mode = zfb01_n.

  LOOP AT gt_dridx INTO gs_dridx.

    CLEAR ls_disp.
    ls_disp = gt_disp[ gs_dridx-index ].

    CLEAR : gt_bdcdata, gt_bdcdata[], gt_msgtab, gt_msgtab[].

*- 화면 : 0102
    PERFORM dynpro USING:   'X'   'SAPMF05L'                  '0102',
                            ' '   'BDC_OKCODE'                '/00',
                            ' '   'RF05L-BELNR'
                            ls_disp-belnr,
                            ' '   'RF05L-BUKRS'                pa_bukrs,
                            ' '   'RF05L-GJAHR'
                            ls_disp-budat(4),
                            ' '   'RF05L-BUZEI'
                            ls_disp-buzei,
                            ' '   'RF05L-XKKRE'                abap_true
                            .


*- 화면 : 0302
    PERFORM dynpro USING:   'X'   'SAPMF05L'                  '0302',
                            ' '   'BDC_OKCODE'                '=ZK'.
    "지급조건
    IF gs_chc-zterm IS NOT INITIAL.
      PERFORM dynpro USING: ' '   'BSEG-ZTERM'
      gs_chc-zterm.

      ls_disp-zterm  = gs_chc-zterm.
    ENDIF.

    "지급기산일(지급기산일을 입력한 경우, 해당 일자를 지급예정일로 활용 -> 일수는 제거함)
    IF gs_chc-zfbdt IS NOT INITIAL.
      PERFORM dynpro USING: ' '   'BSEG-ZFBDT'
      gs_chc-zfbdt,
                            ' '   'BSEG-ZBD1T'                 ' '.

      ls_disp-zfbdt  = gs_chc-zfbdt.
    ENDIF.


*- 화면 : 1302
    PERFORM dynpro USING:   'X'   'SAPMF05L'                  '1302',
                            ' '   'BDC_OKCODE'                '=ENTR'.

    "파트너은행유형
    IF gs_chc-bvtyp IS NOT INITIAL.
      PERFORM dynpro USING: ' '   'BSEG-BVTYP'
      gs_chc-bvtyp.

      ls_disp-bvtyp  = gs_chc-bvtyp.
    ENDIF.

**    "참조키3(가상계좌 정보)
**    "  참조키3의 경우, 입력값 그대로 처리(공란일 경우 공란으로 지정되도록)
**    PERFORM dynpro USING: ' '   'BSEG-XREF3'
*gs_chc-xref3.
**    ls_disp-xref3  = gs_chc-xref3.


*- 화면 : 0302
    PERFORM dynpro USING: 'X'   'SAPMF05L'                  '0302',
                          ' '   'BDC_OKCODE'                '=AE'.


    CALL TRANSACTION 'FB09'  USING gt_bdcdata
                             UPDATE   'S'
                             MODE     lv_bdc_mode
                             MESSAGES INTO gt_msgtab.

    READ TABLE gt_msgtab WITH KEY msgid = 'F5' msgtyp = 'S' msgnr =
    '300'.
    IF sy-subrc = 0.   "성공인 경우

      ls_disp-status = icon_change_text.
      PERFORM make_message CHANGING ls_disp-msg.
      gv_suc_cnt += 1.

    ELSE.
      READ TABLE gt_msgtab WITH KEY msgid = 'F5' msgtyp = 'S' msgnr =
      '303'.
      IF sy-subrc = 0.   "성공인 경우
        ls_disp-status = icon_change_text.
        PERFORM make_message CHANGING ls_disp-msg.
        gv_suc_cnt += 1.

      ELSE.
        READ TABLE gt_msgtab WITH KEY msgtyp = zfb01_error.
        IF sy-subrc = 0.

          PERFORM make_message CHANGING ls_disp-msg.
          ls_disp-status = icon_incomplete.
          gv_err_cnt += 1.

        ENDIF.
      ENDIF.

    ENDIF.

    "-- 일괄변경 추가 처리
    PERFORM set_mass_chg USING    gc_dr
                         CHANGING ls_disp.

    "-- 상태값 처리
    PERFORM set_status_bfe USING ls_disp.

    MODIFY gt_disp FROM ls_disp INDEX gs_dridx-index.


  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form bdc_allw_ap
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM bdc_allw_ap .

  DATA: lv_bdc_mode LIKE rfpdo-allgazmd.
  DATA: ls_disp  TYPE ts_disp.
  DATA: lv_lifnr TYPE lifnr.
  DATA: ls_1110  TYPE zcfbt1110.


*.  BDC 처리
  "AP 지급대상에 해당하는 항목에 대해서만 1차 BDC 처리
  "Credit Memo 는 BDC 처리 후, 관련 송장참조번호로 2차 전표변경 처리 및 ALV 업데이트 처리
  lv_bdc_mode = zfb01_n.

  LOOP AT gt_apidx INTO gs_apidx.

    CLEAR ls_disp.
    ls_disp = gt_disp[ gs_apidx-index ].

    CLEAR : gt_bdcdata, gt_bdcdata[], gt_msgtab, gt_msgtab[],
            lv_lifnr.

    ls_disp-zlspr   = ''.
    ls_disp-kidno   = gv_datum.
    ls_disp-zuonr   = COND #( WHEN ls_disp-zlsch = 'F'
                              THEN ls_disp-zfb_pay_zuonr && ls_disp-kidno+2(6)
                              ELSE ls_disp-zfb_pay_zuonr ).
**    ls_disp-zuonr   = COND #( WHEN ls_disp-zlsch = 'B' OR ls_disp-zlsch
**    = 'D' OR ls_disp-zlsch = 'T' OR  "FB 개별지급 대상
**                                   ls_disp-zlsch = 'E'
**                                   "추가검증[지급조건 추가] : bdc_allw_ap
**                                   THEN ls_disp-zfb_pay_zuonr
**                               WHEN ls_disp-zlsch = 'F'   "FB 합산지급 대상
**                                   THEN
**                               WHEN ls_disp-zlsch = 'G' OR ls_disp-zlsch
**                               = 'H'  "매뉴얼 지급처리 대상
**                                   THEN ls_disp-zfb_pay_zuonr &&
**                                   ls_disp-kidno
**                               ELSE ls_disp-zuonr ).

    "송장참조 Clear 처리(데이터 처리를 위해 지정한 송장참조 정보 삭제)
    IF ls_disp-belnr = ls_disp-rebzg AND
       ls_disp-gjahr = ls_disp-rebzj AND
       ls_disp-buzei = ls_disp-rebzz.

      CLEAR: ls_disp-rebzg, ls_disp-rebzj,ls_disp-rebzz.
    ENDIF.


    "BDC
    PERFORM dynpro USING: 'X'   'SAPMF05L'                  '0102',
                          ' '   'BDC_OKCODE'                '/00',
                          ' '   'RF05L-BELNR'
                          ls_disp-belnr,
                          ' '   'RF05L-BUKRS'                 pa_bukrs,
                          ' '   'RF05L-GJAHR'
                          ls_disp-budat(4),
                          ' '   'RF05L-BUZEI'
                          ls_disp-buzei,
                          ' '   'RF05L-XKKRE'                 abap_true.

    PERFORM dynpro USING: 'X'   'SAPMF05L'                  '0302',
                          ' '   'BDC_OKCODE'                '=AE',
                          ' '   'BSEG-ZLSPR'
                          ls_disp-zlspr,
                          ' '   'BSEG-KIDNO'
                          ls_disp-kidno,
                          ' '   'BSEG-ZUONR'
                          ls_disp-zuonr.

    CALL TRANSACTION 'FB09'  USING gt_bdcdata
                             UPDATE   'S'
                             MODE     lv_bdc_mode
                             MESSAGES INTO gt_msgtab.

    READ TABLE gt_msgtab INTO DATA(ls_msg) WITH KEY msgid = 'F5' msgtyp
    = 'S'.
    IF sy-subrc = 0.   "성공인 경우
      IF ls_msg-msgnr = '300' OR ls_msg-msgnr = '303'.
        TRY.
            INSERT zcfbt1110 FROM @( VALUE #( BASE CORRESPONDING #(
            ls_disp )
                                                                   bukrs
                                                                   =
pa_bukrs
                                                                   gjahr
                                                                   =
ls_disp-budat(4)
                                                                   wrbtr
                                                                   =
                                                                   abs(
ls_disp-wrbtr )
                                                                   dmbtr
                                                                   =
                                                                   abs(
ls_disp-dmbtr )
                                                                   erdat
                                                                   =
sy-datum
                                                                   erzet
                                                                   =
sy-uzeit
                                                                   ernam
                                                                   =
sy-uname ) ).

          CATCH cx_root.
            DATA(lv_error) = zfb01_error.
        ENDTRY.

        IF lv_error IS INITIAL.
          COMMIT WORK.
          ls_disp-status = icon_led_green.
          ls_disp-msg = TEXT-m13.  "지급확정이 정상적으로 처리되었습니다.
          gv_suc_cnt += 1.

        ELSE.
          ROLLBACK WORK.
          ls_disp-status = icon_incomplete.
          ls_disp-msg = TEXT-m14.
          "지급확정 DB Insert Error(시스템관리자에게 문의하세요).
          gv_err_cnt += 1.

        ENDIF.

      ELSE.
        READ TABLE gt_msgtab INDEX 1.
        IF sy-subrc = 0.

          CALL FUNCTION 'MESSAGE_TEXT_BUILD'
            EXPORTING
              msgid               = gt_msgtab-msgid
              msgnr               = gt_msgtab-msgnr
              msgv1               = gt_msgtab-msgv1
              msgv2               = gt_msgtab-msgv2
              msgv3               = gt_msgtab-msgv3
              msgv4               = gt_msgtab-msgv4
            IMPORTING
              message_text_output = ls_disp-msg.

          ls_disp-status = icon_incomplete.
          gv_err_cnt += 1.

        ENDIF.
      ENDIF.

    ELSE.
      READ TABLE gt_msgtab INDEX 1.
      IF sy-subrc = 0.

        CALL FUNCTION 'MESSAGE_TEXT_BUILD'
          EXPORTING
            msgid               = gt_msgtab-msgid
            msgnr               = gt_msgtab-msgnr
            msgv1               = gt_msgtab-msgv1
            msgv2               = gt_msgtab-msgv2
            msgv3               = gt_msgtab-msgv3
            msgv4               = gt_msgtab-msgv4
          IMPORTING
            message_text_output = ls_disp-msg.

        ls_disp-status = icon_incomplete.
        gv_err_cnt += 1.

      ENDIF.
    ENDIF.

    MODIFY gt_disp FROM ls_disp INDEX gs_apidx-index.

    "Credit Memo 대상 지급확정 처리
    PERFORM set_allw_rebzg  USING ls_disp.

  ENDLOOP.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form bdc_allw_dr
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM bdc_allw_dr .



  DATA: lv_bdc_mode LIKE rfpdo-allgazmd.
  DATA: ls_disp  TYPE ts_disp.
  DATA: lv_lifnr TYPE lifnr.
  DATA: ls_1110  TYPE zcfbt1110.


*.  BDC 처리
  lv_bdc_mode = zfb01_n.

  LOOP AT gt_dridx INTO gs_dridx.

    CLEAR ls_disp.
    ls_disp = gt_disp[ gs_dridx-index ].

    CLEAR : gt_bdcdata, gt_bdcdata[], gt_msgtab, gt_msgtab[],
            lv_lifnr.

    ls_disp-zlspr   = ''.
    ls_disp-kidno   = gv_datum.
    ls_disp-zuonr   = COND #( WHEN ls_disp-zlsch = 'F'
                              THEN ls_disp-zfb_pay_zuonr && ls_disp-kidno+2(6)
                              ELSE ls_disp-zfb_pay_zuonr ).
*    ls_disp-zuonr   = COND #( WHEN ls_disp-zlsch = 'B' OR ls_disp-zlsch
*    = 'D' OR ls_disp-zlsch = 'T' OR  "FB 개별지급 대상
*                                   ls_disp-zlsch = 'E'
*                                   "추가검증[지급조건 추가] : bdc_allw_dr
*                                   THEN ls_disp-zfb_pay_zuonr
*                               WHEN ls_disp-zlsch = 'F'   "FB 합산지급 대상
*                                   THEN ls_disp-zfb_pay_zuonr &&
*                                   ls_disp-kidno+2(6)
*                               WHEN ls_disp-zlsch = 'G' OR ls_disp-zlsch
*                               = 'H'  "매뉴얼 지급처리 대상
*                                   THEN ls_disp-zfb_pay_zuonr &&
*                                   ls_disp-kidno
*                               ELSE ls_disp-zuonr ).

    "BDC
    PERFORM dynpro USING: 'X'   'SAPMF05L'                  '0102',
                          ' '   'BDC_OKCODE'                '/00',
                          ' '   'RF05L-BELNR'
                          ls_disp-belnr,
                          ' '   'RF05L-BUKRS'                 pa_bukrs,
                          ' '   'RF05L-GJAHR'
                          ls_disp-budat(4),
                          ' '   'RF05L-BUZEI'
                          ls_disp-buzei,
                          ' '   'RF05L-XKKRE'                 abap_true.

    PERFORM dynpro USING: 'X'   'SAPMF05L'                  '0302',
                          ' '   'BDC_OKCODE'                '=AE',
                          ' '   'BSEG-ZLSPR'
                          ls_disp-zlspr,
*' '   'BSEG-KIDNO'                 ls_disp-kidno,
                          ' '   'BSEG-ZUONR'
                          ls_disp-zuonr,
                          ' '   'BSEG-REBZG'
                          ls_disp-rebzg,
                          ' '   'BSEG-REBZJ'
                          ls_disp-rebzj,
                          ' '   'BSEG-REBZZ'
                          ls_disp-rebzz.

    CALL TRANSACTION 'FB09'  USING gt_bdcdata
                             UPDATE   'S'
                             MODE     lv_bdc_mode
                             MESSAGES INTO gt_msgtab.

    READ TABLE gt_msgtab INTO DATA(ls_msg) WITH KEY msgid = 'F5' msgtyp
    = 'S'.
    IF sy-subrc = 0.   "성공인 경우
      IF ls_msg-msgnr = '300' OR ls_msg-msgnr = '303'.
        TRY.
            INSERT zcfbt1110 FROM @( VALUE #( BASE CORRESPONDING #(
            ls_disp )
                                                                   bukrs
                                                                   =
pa_bukrs
                                                                   gjahr
                                                                   =
ls_disp-budat(4)
                                                                   wrbtr
                                                                   =
                                                                   abs(
ls_disp-wrbtr )
                                                                   dmbtr
                                                                   =
                                                                   abs(
ls_disp-dmbtr )
                                                                   erdat
                                                                   =
sy-datum
                                                                   erzet
                                                                   =
sy-uzeit
                                                                   ernam
                                                                   =
sy-uname ) ).

          CATCH cx_root.
            DATA(lv_error) = zfb01_error.
        ENDTRY.

        IF lv_error IS INITIAL.
          COMMIT WORK.
          ls_disp-status = icon_led_green.
          ls_disp-msg = TEXT-m13.  "지급확정이 정상적으로 처리되었습니다.
          gv_suc_cnt += 1.

        ELSE.
          ROLLBACK WORK.
          ls_disp-status = icon_incomplete.
          ls_disp-msg = TEXT-m14.
          "지급확정 DB Insert Error(시스템관리자에게 문의하세요).
          gv_err_cnt += 1.

        ENDIF.

      ELSE.
        READ TABLE gt_msgtab INDEX 1.
        IF sy-subrc = 0.

          CALL FUNCTION 'MESSAGE_TEXT_BUILD'
            EXPORTING
              msgid               = gt_msgtab-msgid
              msgnr               = gt_msgtab-msgnr
              msgv1               = gt_msgtab-msgv1
              msgv2               = gt_msgtab-msgv2
              msgv3               = gt_msgtab-msgv3
              msgv4               = gt_msgtab-msgv4
            IMPORTING
              message_text_output = ls_disp-msg.

          ls_disp-status = icon_incomplete.
          gv_err_cnt += 1.

        ENDIF.
      ENDIF.

    ELSE.
      READ TABLE gt_msgtab INDEX 1.
      IF sy-subrc = 0.

        CALL FUNCTION 'MESSAGE_TEXT_BUILD'
          EXPORTING
            msgid               = gt_msgtab-msgid
            msgnr               = gt_msgtab-msgnr
            msgv1               = gt_msgtab-msgv1
            msgv2               = gt_msgtab-msgv2
            msgv3               = gt_msgtab-msgv3
            msgv4               = gt_msgtab-msgv4
          IMPORTING
            message_text_output = ls_disp-msg.

        ls_disp-status = icon_incomplete.
        gv_err_cnt += 1.

      ENDIF.
    ENDIF.

    MODIFY gt_disp FROM ls_disp INDEX gs_dridx-index.

  ENDLOOP.


***.
**  DATA: ls_disp     TYPE ts_disp,
**        lv_idx      TYPE lvc_index,
**        lv_chk,
**        lv_msg(200) TYPE c.
**
**  DATA: ls_bseg   TYPE bseg,
**        ls_ap     TYPE bseg,
**        lt_buztab	TYPE tpit_t_buztab,
**        lt_fldtab	TYPE tpit_t_fname,
**        lt_errtab	TYPE tpit_t_errdoc.
**
**
**
***.
**  LOOP AT gt_dridx INTO gs_dridx.
**
**    "Index 지정
**    CLEAR: lv_idx, ls_disp.
**    lv_idx = sy-tabix.
**    ls_disp = gt_disp[ gs_dridx-index ].
**
***.
**    CLEAR: lt_buztab[], lt_fldtab[], lt_errtab[],
**           ls_bseg, ls_ap.
**
**
***. 값을 변경할 전표 품목 정보
**    SELECT
**      bukrs, belnr, gjahr, buzei,
**      koart, umskz, bschl, mwart, mwskz
**    FROM bseg
**    WHERE bukrs EQ @ls_disp-bukrs
**      AND belnr EQ @ls_disp-belnr
**      AND gjahr EQ @ls_disp-gjahr
**      AND buzei EQ @ls_disp-buzei
**    INTO CORRESPONDING FIELDS OF TABLE @lt_buztab.
**
**    IF sy-subrc NE 0.
**      EXIT.
**    ENDIF.
**
***. 변경 대상 필드 지정 & 변경값 지정
**    lt_fldtab = VALUE #( ( fname = 'ZLSPR' aenkz = 'X' )     "지급보류
**                         ( fname = 'ZUONR' aenkz = 'X' )
**                         ( fname = 'REBZG' aenkz = 'X' )
**                         ( fname = 'REBZJ' aenkz = 'X' )
**                         ( fname = 'REBZZ' aenkz = 'X' ) ).  "지정
**
**    ls_bseg-zlspr = ''.
**    ls_bseg-zuonr   = COND #( WHEN ls_disp-zlsch = 'B' OR
*ls_disp-zlsch = 'D' OR ls_disp-zlsch = 'T'   "FB 개별지급 대상
**                                   THEN ls_disp-zfb_pay_zuonr
**                               WHEN ls_disp-zlsch = 'E'   "FB 합산지급 대상
**                                   THEN ls_disp-zfb_pay_zuonr &&
*gv_datum+2(6)
**                               WHEN ls_disp-zlsch = 'G' OR
*ls_disp-zlsch = 'H'  "매뉴얼 지급처리 대상
**                                   THEN ls_disp-zfb_pay_zuonr &&
*gv_datum
**                               ELSE ls_disp-zuonr ).
**    ls_bseg-rebzg = ls_disp-rebzg.
**    ls_bseg-rebzj = ls_disp-rebzj.
**    ls_bseg-rebzz = ls_disp-rebzz.
**
***.
**    CALL FUNCTION 'FI_ITEMS_MASS_CHANGE'
**      EXPORTING
**        s_bseg     = ls_bseg
**      IMPORTING
**        errtab     = lt_errtab[]
**      TABLES
**        it_buztab  = lt_buztab
**        it_fldtab  = lt_fldtab
**      EXCEPTIONS
**        bdc_errors = 1
**        OTHERS     = 2.
**
**    IF sy-subrc NE 0.
**      IF lt_errtab[] IS NOT INITIAL.
**        PERFORM make_change_message USING    lt_errtab[]
**                                    CHANGING lv_chk
**                                             lv_msg.
**      ENDIF.
**
**    ELSE.
**      lv_chk = zfb01_success.
**
**    ENDIF.
**
**    "-- 처리 결과 성공
**    IF lv_chk = zfb01_success.
**      "Insert 처리 데이터 구성
**      ls_disp-zlspr     = ls_bseg-zlspr.  "지급보류
**      ls_disp-kidno     = gv_datum.       "지급확정일
**      ls_disp-zuonr     = ls_bseg-zuonr.  "지정
**
**      "Insert 지급확정
**      TRY.
**          INSERT zcfbt1110 FROM @( VALUE #( BASE CORRESPONDING #(
*ls_disp )
**                                                                 bukrs
*= pa_bukrs
**                                                                 gjahr
*= ls_disp-budat(4)
**                                                                 wrbtr
*= abs( ls_disp-wrbtr )
**                                                                 dmbtr
*= abs( ls_disp-dmbtr )
**                                                                 erdat
*= sy-datum
**                                                                 erzet
*= sy-uzeit
**                                                                 ernam
*= sy-uname ) ).
**        CATCH cx_root.
**          DATA(lv_error) = zfb01_error.
**      ENDTRY.
**
**      IF lv_error IS INITIAL.
**        COMMIT WORK.
**        ls_disp-status = icon_led_green.
**        ls_disp-msg = TEXT-m13.  "지급확정이 정상적으로 처리되었습니다.
**        gv_suc_cnt += 1.
**
**      ELSE.
**        ROLLBACK WORK.
**        ls_disp-status = icon_incomplete.
**        ls_disp-msg = TEXT-m14.  "지급확정 DB Insert Error(시스템관리자에게
*문의하세요).
**        gv_err_cnt += 1.
**
**      ENDIF.
**
**      "-- 처리 결과 실패
**    ELSE.
**      ls_disp-status    = '@02@'.  "ICON_INCOMPLETE
**      ls_disp-msg       = lv_msg.
**
**      gv_err_cnt += 1.
**
**    ENDIF.
**
**    "결과 ALV 업데이트
**    MODIFY gt_disp FROM ls_disp INDEX gs_dridx-index.
**
**  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form bdc_lock_ap
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM bdc_lock_ap .

*.
  DATA: lv_bdc_mode LIKE rfpdo-allgazmd.
  DATA: ls_disp TYPE ts_disp.


*.  BDC 처리
  "AP 지급대상에 해당하는 항목에 대해서만 1차 BDC 처리
  "Credit Memo 는 BDC 처리 후, 관련 송장참조번호로 2차 전표변경 처리 및 ALV 업데이트 처리
  "  set_mass_chg -> set_chg_rebzg
  lv_bdc_mode = zfb01_n.

  LOOP AT gt_apidx INTO gs_apidx.

    CLEAR ls_disp.
    ls_disp = gt_disp[ gs_apidx-index ].

    CLEAR : gt_bdcdata, gt_bdcdata[], gt_msgtab, gt_msgtab[].


**    ls_disp-zlspr   = ''.
    ls_disp-kidno   = ''.
    ls_disp-zuonr   = COND #( WHEN ls_disp-zlsch = 'B' OR
                                   ls_disp-zlsch = 'D' OR
                                   ls_disp-zlsch = 'T' OR
                                   ls_disp-zlsch = 'E' OR
                                   ls_disp-zlsch = 'F' OR
                                   ls_disp-zlsch = 'G' OR
                                   ls_disp-zlsch = 'H'
                                      THEN ''
                                 ELSE ls_disp-zuonr ).



    PERFORM dynpro USING: 'X'   'SAPMF05L'         '0102',
                          ' '   'BDC_OKCODE'       '/00',
                          ' '   'RF05L-BELNR'      ls_disp-belnr,
                          ' '   'RF05L-BUKRS'      pa_bukrs,
                          ' '   'RF05L-GJAHR'      ls_disp-budat(4),
                          ' '   'RF05L-BUZEI'      ls_disp-buzei,
                          ' '   'RF05L-XKKRE'      abap_true.

    PERFORM dynpro USING: 'X'   'SAPMF05L'          '0302',
                          ' '   'BDC_OKCODE'        '=AE',
                          ' '   'BSEG-ZLSPR'        ls_disp-zlspr,
                          ' '   'BSEG-KIDNO'        ls_disp-kidno,
                          ' '   'BSEG-ZUONR'        ls_disp-zuonr.

    CALL TRANSACTION 'FB09'  USING gt_bdcdata
                             UPDATE   'S'
                             MODE     lv_bdc_mode
                             MESSAGES INTO gt_msgtab.

    READ TABLE gt_msgtab INTO DATA(ls_msg)
                         WITH KEY msgid = 'F5' msgtyp = 'S'.
    IF sy-subrc = 0.   "성공인 경우
      IF ls_msg-msgnr = '300' OR ls_msg-msgnr = '303'.
        "zcfbt1110 테이블 DELETE 처리
        DELETE FROM zcfbt1110 WHERE bukrs = pa_bukrs
                               AND belnr = ls_disp-belnr
                               AND gjahr = ls_disp-budat(4)
                               AND buzei = ls_disp-buzei.
        IF  sy-subrc = 0.
          ls_disp-status = icon_led_red.
          ls_disp-msg = '지급확정이 취소되었습니다.'.
          gv_suc_cnt += 1.

        ELSE.
          ls_disp-status = icon_incomplete.
          ls_disp-msg = '지급확정 데이터 삭제에 실패했습니다. 시스템관리자에게 문의해주세요.'.
          gv_err_cnt += 1.

        ENDIF.

      ELSE.
        READ TABLE gt_msgtab INDEX 1.
        IF sy-subrc = 0.

          CALL FUNCTION 'MESSAGE_TEXT_BUILD'
            EXPORTING
              msgid               = gt_msgtab-msgid
              msgnr               = gt_msgtab-msgnr
              msgv1               = gt_msgtab-msgv1
              msgv2               = gt_msgtab-msgv2
              msgv3               = gt_msgtab-msgv3
              msgv4               = gt_msgtab-msgv4
            IMPORTING
              message_text_output = ls_disp-msg.

          ls_disp-status = icon_incomplete.

          gv_err_cnt += 1.

        ENDIF.
      ENDIF.

      "실패인 경우
    ELSE.
      READ TABLE gt_msgtab INDEX 1.
      IF sy-subrc = 0.

        CALL FUNCTION 'MESSAGE_TEXT_BUILD'
          EXPORTING
            msgid               = gt_msgtab-msgid
            msgnr               = gt_msgtab-msgnr
            msgv1               = gt_msgtab-msgv1
            msgv2               = gt_msgtab-msgv2
            msgv3               = gt_msgtab-msgv3
            msgv4               = gt_msgtab-msgv4
          IMPORTING
            message_text_output = ls_disp-msg.

        ls_disp-status = icon_incomplete.

        gv_err_cnt += 1.

      ENDIF.


    ENDIF.

    "
    MODIFY gt_disp FROM ls_disp INDEX gs_apidx-index.

    "Credit Memo 대상 지급확정 처리
    PERFORM set_rejc_rebzg  USING ls_disp.

  ENDLOOP.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form bdc_lock_dr
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM bdc_lock_dr .

*.
  DATA: lv_bdc_mode LIKE rfpdo-allgazmd.
  DATA: ls_disp TYPE ts_disp.


*.  BDC 처리
  "AP 지급대상에 해당하는 항목에 대해서만 1차 BDC 처리
  "Credit Memo 는 BDC 처리 후, 관련 송장참조번호로 2차 전표변경 처리 및 ALV 업데이트 처리
  "  set_mass_chg -> set_chg_rebzg
  lv_bdc_mode = zfb01_n.

  LOOP AT gt_dridx INTO gs_dridx.

    CLEAR ls_disp.
    ls_disp = gt_disp[ gs_dridx-index ].

    CLEAR : gt_bdcdata, gt_bdcdata[], gt_msgtab, gt_msgtab[].


**    ls_disp-zlspr   = 'A'.
*    ls_disp-kidno   = ''.
    ls_disp-zuonr   = COND #( WHEN ls_disp-zlsch = 'B' OR
                                   ls_disp-zlsch = 'D' OR
                                   ls_disp-zlsch = 'T' OR
                                   ls_disp-zlsch = 'E' OR
                                   ls_disp-zlsch = 'F' OR
                                   ls_disp-zlsch = 'G' OR
                                   ls_disp-zlsch = 'H'
                                      THEN ''
                                 ELSE ls_disp-zuonr ).


    PERFORM dynpro USING: 'X'   'SAPMF05L'           '0102',
                          ' '   'BDC_OKCODE'         '/00',
                          ' '   'RF05L-BELNR'        ls_disp-belnr,
                          ' '   'RF05L-BUKRS'        pa_bukrs,
                          ' '   'RF05L-GJAHR'        ls_disp-budat(4),
                          ' '   'RF05L-BUZEI'        ls_disp-buzei,
                          ' '   'RF05L-XKKRE'        abap_true.

    PERFORM dynpro USING: 'X'   'SAPMF05L'           '0302',
                          ' '   'BDC_OKCODE'         '=AE',
                          ' '   'BSEG-ZLSPR'          ls_disp-zlspr,
*                          ' '   'BSEG-KIDNO'         ls_disp-kidno,
                          ' '   'BSEG-ZUONR'          ls_disp-zuonr,
                          ' '   'BSEG-REBZG'          '',
                          ' '   'BSEG-REBZJ'          '',
                          ' '   'BSEG-REBZZ'          ''.

    CALL TRANSACTION 'FB09'  USING gt_bdcdata
                             UPDATE   'S'
                             MODE     lv_bdc_mode
                             MESSAGES INTO gt_msgtab.

    READ TABLE gt_msgtab INTO DATA(ls_msg)
                          WITH KEY msgid = 'F5' msgtyp = 'S'.
    IF sy-subrc = 0.   "성공인 경우
      IF ls_msg-msgnr = '300' OR ls_msg-msgnr = '303'.
        "zcfbt1110 테이블 DELETE 처리
        DELETE FROM zcfbt1110 WHERE bukrs = pa_bukrs
                               AND belnr = ls_disp-belnr
                               AND gjahr = ls_disp-budat(4)
                               AND buzei = ls_disp-buzei.
        IF  sy-subrc = 0.
          ls_disp-status = icon_led_red.
          ls_disp-msg = '지급확정이 취소되었습니다.'.
          gv_suc_cnt += 1.

        ELSE.
          ls_disp-status = icon_incomplete.
          ls_disp-msg = '지급확정 데이터 삭제에 실패했습니다. 시스템관리자에게 문의해주세요.'.
          gv_err_cnt += 1.

        ENDIF.

      ELSE.
        READ TABLE gt_msgtab INDEX 1.
        IF sy-subrc = 0.

          CALL FUNCTION 'MESSAGE_TEXT_BUILD'
            EXPORTING
              msgid               = gt_msgtab-msgid
              msgnr               = gt_msgtab-msgnr
              msgv1               = gt_msgtab-msgv1
              msgv2               = gt_msgtab-msgv2
              msgv3               = gt_msgtab-msgv3
              msgv4               = gt_msgtab-msgv4
            IMPORTING
              message_text_output = ls_disp-msg.

          ls_disp-status = icon_incomplete.

          gv_err_cnt += 1.

        ENDIF.
      ENDIF.

      "실패인 경우
    ELSE.
      READ TABLE gt_msgtab INDEX 1.
      IF sy-subrc = 0.

        CALL FUNCTION 'MESSAGE_TEXT_BUILD'
          EXPORTING
            msgid               = gt_msgtab-msgid
            msgnr               = gt_msgtab-msgnr
            msgv1               = gt_msgtab-msgv1
            msgv2               = gt_msgtab-msgv2
            msgv3               = gt_msgtab-msgv3
            msgv4               = gt_msgtab-msgv4
          IMPORTING
            message_text_output = ls_disp-msg.

        ls_disp-status = icon_incomplete.

        gv_err_cnt += 1.

      ENDIF.


    ENDIF.

    "
    MODIFY gt_disp FROM ls_disp INDEX gs_dridx-index.

  ENDLOOP.


***.
**  DATA: ls_disp     TYPE ts_disp,
**        lv_idx      TYPE lvc_index,
**        lv_chk,
**        lv_msg(200) TYPE c.
**  DATA: ls_bseg   TYPE bseg,
**        ls_ap     TYPE bseg,
**        lt_buztab	TYPE tpit_t_buztab,
**        lt_fldtab	TYPE tpit_t_fname,
**        lt_errtab	TYPE tpit_t_errdoc.
**
**
***. 변경된 지급대상 전표번호에 해당하는 Credit Memo에 대해 처리
**  LOOP AT gt_dridx INTO gs_dridx.
**
**    "Index 지정
**    CLEAR: lv_idx, lv_chk, ls_disp, ls_bseg.
**    lv_idx = sy-tabix.
**
**    ls_disp = gt_disp[ gs_dridx-index ].
**
****    "Credit Memo 지급확정 처리 (FI_ITEMS_MASS_CHANGE)
****    PERFORM fi_item_mass_rejc_cm  USING  ps_disp
****                                         ls_disp
****                                         lv_chk
****                                         lv_msg.
**
***------
***.
**    CLEAR: lt_buztab[], lt_fldtab[], lt_errtab[],
**           ls_bseg, ls_ap.
**
**
***. 값을 변경할 전표 품목 정보
**    SELECT
**      bukrs, belnr, gjahr, buzei,
**      koart, umskz, bschl, mwart, mwskz
**    FROM bseg
**    WHERE bukrs EQ @ls_disp-bukrs
**      AND belnr EQ @ls_disp-belnr
**      AND gjahr EQ @ls_disp-gjahr
**      AND buzei EQ @ls_disp-buzei
**    INTO CORRESPONDING FIELDS OF TABLE @lt_buztab.
**
**    IF sy-subrc NE 0.
**      EXIT.
**    ENDIF.
**
***. 변경 대상 필드 지정 & 변경값 지정
**    lt_fldtab = VALUE #( ( fname = 'ZLSPR' aenkz = 'X' )     "지급보류
**                         ( fname = 'ZUONR' aenkz = 'X' ) ).  "지정
**
**    ls_bseg-zlspr = 'A'.
**    ls_bseg-zuonr = ''.
**
***.
**    CALL FUNCTION 'FI_ITEMS_MASS_CHANGE'
**      EXPORTING
**        s_bseg     = ls_bseg
**      IMPORTING
**        errtab     = lt_errtab[]
**      TABLES
**        it_buztab  = lt_buztab
**        it_fldtab  = lt_fldtab
**      EXCEPTIONS
**        bdc_errors = 1
**        OTHERS     = 2.
**
**    IF sy-subrc NE 0.
**      IF lt_errtab[] IS NOT INITIAL.
**        PERFORM make_change_message USING    lt_errtab[]
**                                    CHANGING lv_chk
**                                             lv_msg.
**      ENDIF.
**
**    ELSE.
**      lv_chk = zfb01_success.
**
**    ENDIF.
**
***------
**
**    "-- 처리 결과 성공
**    IF lv_chk = zfb01_success.
**      "Insert 처리 데이터 구성
**      ls_disp-zlspr     = ls_bseg-zlspr.  "지급보류
***      ls_disp-kidno     = ps_disp-kidno.  "지급참조(집행예정일)
**      ls_disp-zuonr     = ls_bseg-zuonr.  "지정
**
**      "zcfbt1110 테이블 DELETE 처리(Credit Memo)
**      DELETE FROM zcfbt1110 WHERE bukrs = pa_bukrs
**                             AND belnr = ls_disp-belnr
**                             AND gjahr = ls_disp-gjahr
**                             AND buzei = ls_disp-buzei.
**
**      IF  sy-subrc = 0.
**        ls_disp-status = icon_led_red.
**        ls_disp-msg = '지급확정이 취소되었습니다.'.
**        gv_suc_cnt += 1.
**
**      ELSE.
**        ls_disp-status = icon_incomplete.
**        ls_disp-msg = '지급확정 데이터 삭제에 실패했습니다. 시스템관리자에게 문의해주세요.'.
**        gv_err_cnt += 1.
**
**      ENDIF.
**
**      "-- 처리 결과 실패
**    ELSE.
**      ls_disp-status    = '@02@'.  "ICON_INCOMPLETE
**      ls_disp-msg       = lv_msg.
**
**      gv_err_cnt += 1.
**
**    ENDIF.
**
**    "결과 ALV 업데이트
**    MODIFY gt_disp FROM ls_disp INDEX gs_dridx-index.
**
**  ENDLOOP.




ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_evt_user_command_gwrq
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM on_evt_user_command_gwrq .

*  DATA lv_form_key TYPE zceca_form_key.
*  DATA lv_drafter TYPE text12.
*  DATA : BEGIN OF lt_plan OCCURS 0,
*           zuonr TYPE  bsik-zuonr,
*           zlsch TYPE  bsik-zlsch,
*           waers TYPE  bsik-waers,  "통화키
**           dmbtr(18),  "현지통화금액
**           wrbtr(18),  "거래금액
*           dmbtr TYPE  bsik-dmbtr,  "현지통화금액
*           wrbtr TYPE  bsik-wrbtr,  "거래금액
*         END OF lt_plan.
*  DATA : BEGIN OF lt_sum OCCURS 0,
*           zlsch TYPE  bsik-zlsch,
*           waers TYPE  bsik-waers,  "통화키
*           dmbtr TYPE  bsik-dmbtr,  "현지통화금액
*         END OF lt_sum.
*
*  DATA : lv_row_b TYPE i,
*         lv_row_d TYPE i,
*         lv_row_e TYPE i,
*         lv_row_f TYPE i,
*         lv_row_g TYPE i,
*         lv_row_h TYPE i,
*         lv_row_t TYPE i.
*
*  DATA: lt_cell TYPE zcl_ca_conv_abap_to_html=>tt_cell_value,
*        lv_rows TYPE i.
*
*  DATA: lt_html   TYPE soli_tab,
*        lt_text   TYPE TABLE OF text100,
*        lv_reason TYPE string.
*
*  DATA lt_fcat  TYPE lvc_t_fcat.
*  DATA ls_fcat  TYPE lvc_s_fcat.
*
*  DATA: lt_disp_b TYPE tt_plan,  "원화이체
*        lt_disp_d TYPE tt_plan,  "가상계좌
*        lt_disp_e TYPE tt_plan,  "임직원지급
*        lt_disp_f TYPE tt_plan,  "법인카드
*        lt_disp_g TYPE tt_plan,  "지로납부
*        lt_disp_h TYPE tt_plan,  "자동이체
*        lt_disp_t TYPE tt_plan,  "해외송금
*        ls_disp   TYPE ts_plan.
*
*  DATA : lt_merge TYPE zcl_ca_approval=>tt_merge_line.
*
**. 미지정 점검 후,  선택 라인 처리
*  PERFORM check_line USING gv_chk.
*  CHECK gv_chk IS INITIAL.
*
*  grf_grid->get_grid( )->get_selected_rows(
*  IMPORTING et_index_rows = DATA(lt_index) ).
*  DELETE lt_index WHERE rowtype IS NOT INITIAL.
*  gt_ucomm = VALUE #( FOR ls_row IN lt_index
*  ( VALUE #( gt_disp[ ls_row-index ] OPTIONAL ) ) ).
*
*
*  CASE sy-uname.
*    WHEN 'CON_TR03'.
*      lv_drafter = '240403'.
*    WHEN 'CON_FI01'.
*      lv_drafter = '240402'.
*    WHEN OTHERS.
*      lv_drafter = 'superadmin'.
*  ENDCASE.
*
*  PERFORM make_field TABLES lt_fcat USING 'SEQ' space 'L' '2'.
*  PERFORM make_field TABLES lt_fcat USING 'LIFNR' '공급업체' 'L' '10'.
*  PERFORM make_field TABLES lt_fcat USING 'NAME1' '공급업체명' 'L' '15'.
*  PERFORM make_field TABLES lt_fcat USING 'TXT20' '계정명' 'L' '15'.
*  PERFORM make_field TABLES lt_fcat USING 'BANKA' '은행명' 'L' '15'.
*  PERFORM make_field TABLES lt_fcat USING 'BANKL' '은행코드' 'L' '15'.
*  PERFORM make_field TABLES lt_fcat USING 'BANKN' '계좌번호' 'L' '15'.
*  PERFORM make_field TABLES lt_fcat USING 'DMBTR' '금액' 'R' '18'.
*  PERFORM make_field TABLES lt_fcat USING 'WRBTR' '금액(외화)' 'R' '18'.
*  PERFORM make_field TABLES lt_fcat USING 'SGTXT' '적요' 'L' '40'.
*
*  LOOP AT gt_ucomm INTO gs_ucomm.
*    MOVE-CORRESPONDING gs_ucomm TO lt_plan.
*    lt_plan-wrbtr = COND #( WHEN gs_ucomm-wrbtr IS INITIAL THEN space ELSE gs_ucomm-wrbtr ).
*    lt_plan-dmbtr = COND #( WHEN gs_ucomm-dmbtr IS INITIAL THEN space ELSE gs_ucomm-dmbtr  ).
*    COLLECT lt_plan.
*
*    MOVE-CORRESPONDING gs_ucomm TO lt_sum.
*    COLLECT lt_sum.
*  ENDLOOP.
*
*  LOOP AT lt_plan.
*    MOVE-CORRESPONDING lt_plan TO ls_disp.
*    ls_disp-wrbtr = COND #( WHEN lt_plan-waers <> 'KRW' AND lt_plan-wrbtr IS NOT INITIAL THEN |{ lt_plan-wrbtr CURRENCY = lt_plan-waers NUMBER = ENVIRONMENT }| ELSE space ).
*    IF ls_disp-wrbtr IS NOT INITIAL.
*      ls_disp-wrbtr = lt_plan-waers && ls_disp-wrbtr.
*    ENDIF.
*    ls_disp-dmbtr = COND #( WHEN lt_plan-waers = 'KRW' AND lt_plan-dmbtr IS NOT INITIAL THEN |{ lt_plan-dmbtr CURRENCY = lt_plan-waers NUMBER = ENVIRONMENT }| ELSE space ).
*
*    READ TABLE gt_ucomm INTO gs_ucomm WITH KEY zuonr = lt_plan-zuonr.
*    IF sy-subrc = 0.
*      ls_disp-lifnr     = |{ gs_ucomm-lifnr ALPHA = OUT }|.  "구매처
*      ls_disp-name1     = gs_ucomm-name1.  "구매처명
*      ls_disp-txt20     = gs_ucomm-txt20.  "계정명
*      ls_disp-banka     = gs_ucomm-banka.   "입금은행명
*      ls_disp-bankl     = gs_ucomm-bankl.   "은행 국가 키
*      ls_disp-bankn     = gs_ucomm-bankn.   "은행 계정 번호
*      ls_disp-zfb_bankn = gs_ucomm-zfb_bankn.  "입금계좌
*      ls_disp-sgtxt     = gs_ucomm-sgtxt.  "적요
*    ENDIF.
*    CASE lt_plan-zlsch.
*      WHEN 'B'.
*        lv_row_b += 1.
*        ls_disp-seq = lv_row_b.
*        APPEND ls_disp TO lt_disp_b. CLEAR ls_disp.
*      WHEN 'D'.
*        lv_row_d += 1.
*        ls_disp-seq = lv_row_d.
*        APPEND ls_disp TO lt_disp_d. CLEAR ls_disp.
*      WHEN 'E'.
*        lv_row_e += 1.
*        ls_disp-seq = lv_row_e.
*        APPEND ls_disp TO lt_disp_e. CLEAR ls_disp.
*      WHEN 'F'.
*        lv_row_f += 1.
*        ls_disp-seq = lv_row_f.
*        APPEND ls_disp TO lt_disp_f. CLEAR ls_disp.
*      WHEN 'G'.
*        lv_row_g += 1.
*        ls_disp-seq = lv_row_g.
*        APPEND ls_disp TO lt_disp_g. CLEAR ls_disp.
*      WHEN 'H'.
*        lv_row_h += 1.
*        ls_disp-seq = lv_row_h.
*        APPEND ls_disp TO lt_disp_h. CLEAR ls_disp.
*      WHEN 'T'.
*        lv_row_t += 1.
*        ls_disp-seq = lv_row_t.
*        APPEND ls_disp TO lt_disp_t. CLEAR ls_disp.
*    ENDCASE.
*  ENDLOOP.
*
**지급방법에 따라
****원화이체
*  IF lt_disp_b[] IS NOT INITIAL.
*    READ TABLE lt_sum WITH KEY zlsch = 'B'.
*    lt_merge = VALUE #( ( index     = CONV #( lines( lt_disp_b ) + 1 )
*                          fieldname = 'DMBTR'
*                          value     = |{ lt_sum-dmbtr CURRENCY = 'KRW' NUMBER = ENVIRONMENT }|
*                          name      = space
*                          style     = VALUE #( text_align = 'right' ) ) ).
*    INSERT LINES OF zcl_ca_approval=>conv_table_contents(
*                      it_data        = lt_disp_b
*                      it_fcat        = lt_fcat
*                      iv_table_title = '원화이체'
*                      iv_relative_width = abap_on
*                       it_merge_lines = lt_merge
*                      ) INTO TABLE lt_html.
*  ENDIF.
*
****가상계좌
*  IF lt_disp_d[] IS NOT INITIAL.
*    CLEAR :  lt_merge,  lt_merge[].
*    READ TABLE lt_sum WITH KEY zlsch = 'D'.
*    lt_merge = VALUE #( ( index     = CONV #( lines( lt_disp_d ) + 1 )
*                          fieldname = 'DMBTR'
*                          value     = |{ lt_sum-dmbtr CURRENCY = 'KRW' NUMBER = ENVIRONMENT }|
*                          name      = space
*                          style     = VALUE #( text_align = 'right' ) ) ).
*    INSERT LINES OF zcl_ca_approval=>conv_table_contents(
*                      it_data        = lt_disp_d
*                      it_fcat        = lt_fcat
*                      iv_table_title = '가상계좌'
*                      iv_relative_width = abap_on
*                      it_merge_lines = lt_merge
*                      ) INTO TABLE lt_html.
*  ENDIF.
*
****임직원지급
*  IF lt_disp_e[] IS NOT INITIAL.
*    CLEAR :  lt_merge,  lt_merge[].
*    READ TABLE lt_sum WITH KEY zlsch = 'E'.
*    lt_merge = VALUE #( ( index     = CONV #( lines( lt_disp_e ) + 1 )
*                          fieldname = 'DMBTR'
*                          value     = |{ lt_sum-dmbtr CURRENCY = 'KRW' NUMBER = ENVIRONMENT }|
*                          name      = space
*                          style     = VALUE #( text_align = 'right' ) ) ).
*    INSERT LINES OF zcl_ca_approval=>conv_table_contents(
*                      it_data        = lt_disp_e
*                      it_fcat        = lt_fcat
*                      iv_table_title = '임직원지급'
*                      iv_relative_width = abap_on
*                      it_merge_lines = lt_merge
*                      ) INTO TABLE lt_html.
*  ENDIF.
*
****법인카드
*  IF lt_disp_f[] IS NOT INITIAL.
*    CLEAR :  lt_merge,  lt_merge[].
*    READ TABLE lt_sum WITH KEY zlsch = 'F'.
*    lt_merge = VALUE #( ( index     = CONV #( lines( lt_disp_f ) + 1 )
*                          fieldname = 'DMBTR'
*                          value     = |{ lt_sum-dmbtr CURRENCY = 'KRW' NUMBER = ENVIRONMENT }|
*                          name      = space
*                          style     = VALUE #( text_align = 'right' ) ) ).
*    INSERT LINES OF zcl_ca_approval=>conv_table_contents(
*                    it_data        = lt_disp_f
*                    it_fcat        = lt_fcat
*                    iv_table_title = '법인카드'
*                    iv_relative_width = abap_on
*                    it_merge_lines = lt_merge
*                    ) INTO TABLE lt_html.
*  ENDIF.
*
****지로납부
*  IF lt_disp_g[] IS NOT INITIAL.
*    CLEAR :  lt_merge,  lt_merge[].
*    READ TABLE lt_sum WITH KEY zlsch = 'G'.
*    lt_merge = VALUE #( ( index     = CONV #( lines( lt_disp_g ) + 1 )
*                          fieldname = 'DMBTR'
*                          value     = |{ lt_sum-dmbtr CURRENCY = 'KRW' NUMBER = ENVIRONMENT }|
*                          name      = space
*                          style     = VALUE #( text_align = 'right' ) ) ).
*    INSERT LINES OF zcl_ca_approval=>conv_table_contents(
*                    it_data        = lt_disp_g
*                    it_fcat        = lt_fcat
*                    iv_table_title = '지로납부'
*                    iv_relative_width = abap_on
*                    it_merge_lines = lt_merge
*                    ) INTO TABLE lt_html.
*  ENDIF.
*
****자동이체
*  IF lt_disp_h[] IS NOT INITIAL.
*    CLEAR :  lt_merge,  lt_merge[].
*    READ TABLE lt_sum WITH KEY zlsch = 'H'.
*    lt_merge = VALUE #( ( index     = CONV #( lines( lt_disp_h ) + 1 )
*                          fieldname = 'DMBTR'
*                          value     = |{ lt_sum-dmbtr CURRENCY = 'KRW' NUMBER = ENVIRONMENT }|
*                          name      = space
*                          style     = VALUE #( text_align = 'right' ) ) ).
*    INSERT LINES OF zcl_ca_approval=>conv_table_contents(
*                    it_data        = lt_disp_h
*                    it_fcat        = lt_fcat
*                    iv_table_title = '자동이체'
*                    iv_relative_width = abap_on
*                    it_merge_lines = lt_merge
*                    ) INTO TABLE lt_html.
*  ENDIF.
*
****해외송금
*  IF lt_disp_t[] IS NOT INITIAL.
*    CLEAR :  lt_merge,  lt_merge[].
*    lt_merge = VALUE #( ( index     = CONV #( lines( lt_disp_t ) + 1 )
*                          fieldname = 'DMBTR'
*                          value     = |-|
*                          name      = space
*                          style     = VALUE #( text_align = 'right' ) ) ).
*    INSERT LINES OF zcl_ca_approval=>conv_table_contents(
*                  it_data        = lt_disp_t
*                  it_fcat        = lt_fcat
*                  iv_table_title = '해외송금'
*                  iv_relative_width = abap_on
*                  ) INTO TABLE lt_html.
*  ENDIF.
*
****합계 금액
*  lv_rows += 1.
*  DATA lv_tamt TYPE dmbtr.
*  lv_tamt = REDUCE i( INIT sum = 0 FOR wa IN gt_ucomm NEXT sum = sum + wa-dmbtr ).
*
*  APPEND VALUE #( row = lv_rows
*                  col = 1
*                  value = |합  계|
*                  style = VALUE #( font_weight = 'bold' text_align = 'center' )
*                  ) TO lt_cell.
*
*  APPEND VALUE #( row = lv_rows
*                  col = 2
*                  value = |{ lv_tamt CURRENCY = 'KRW' NUMBER = ENVIRONMENT }|
*                  style = VALUE #( font_weight = 'bold' text_align = 'right' )
*                  colspan = 4 ) TO lt_cell.

*  INSERT LINES OF zcl_ca_approval=>add_table( iv_rows         = lv_rows
*                                            iv_cols         = 5
*                                            iv_table_class  = 'info-table'
*                                            is_table_style  = VALUE #( border = '0px' )
*                                            it_cell_value   = lt_cell ) INTO TABLE lt_html.
*
*  DATA: lv_status TYPE zeca_status,
*        lv_key    TYPE zeca_apv_key,
*        lv_msg    TYPE zeca_message.
*
*  lv_form_key = 'WF_SAP_DAILY_EXPENSE_PLAN'.
*  call function 'ZCA_GW_APPROVAL_REQUEST'
*    EXPORTING
*      iv_module   = 'TR'
*      iv_form_key = lv_form_key    "결재품의문 양식키
*      iv_drafter  = lv_drafter
*    IMPORTING
*      ev_status   = lv_status
*      ev_message  = lv_msg
*      ev_apv_key  = lv_key
*    TABLES
*      it_body     = lt_html.
*
*
**lock object 해제 처리( 전자결재 수행결과와 상관없이 lock 삭제함 )
*
*
**8. 처리결과를 ZFBT1112 및 ZFBT1113 에 반영한다.
*  DATA(lv_error) = zfi01_error.
*  IF lv_status = 'S'.
*    PERFORM insert_table USING lv_form_key lv_key
*                         CHANGING lv_error.
*
*    IF lv_error = zfi01_error.
*      MESSAGE s000 DISPLAY LIKE zfb01_error WITH '테이블 ZFBT1112 Insert 오류'.
*    ENDIF.
*  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form make_field
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> P_
*&      --> SPACE
*&      --> P_
*&      --> P_
*&---------------------------------------------------------------------*
FORM make_field  TABLES pt_fcat    TYPE lvc_t_fcat
                  USING p_fieldname
                        p_coltext
                        p_just
                        p_outputlen.

  DATA ls_fcat  TYPE lvc_s_fcat.

  ls_fcat-fieldname = p_fieldname.
  ls_fcat-coltext = p_coltext.
  ls_fcat-reptext = p_coltext.
  ls_fcat-just = p_just.
  ls_fcat-outputlen = p_outputlen.
  APPEND ls_fcat TO pt_fcat.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form insert_table
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM insert_table USING lv_form_key "TYPE zceca_form_key
                        lv_key "TYPE zeca_apv_key
                  CHANGING pv_error.

*  DATA: lt_doc      TYPE TABLE OF zfbs0024,
*        lt_zfbt1113 TYPE TABLE OF zfbt1113.
*
*  SELECT SINGLE *
*    FROM zcat0230
*    INTO @DATA(ls_zcat0230)
*   WHERE form_key = @lv_form_key
*     AND apv_key = @lv_key.
*
*  lt_doc[] = VALUE #( FOR ls_ucomm IN gt_ucomm ( CORRESPONDING #( ls_ucomm ) ) ).
*
**-- 최종로그의 XLAST값 Clear.
*  SELECT b~bukrs, b~belnr, b~gjahr, b~seq,
*         b~doc_gb, b~gw_doc_no, b~form_key, b~apv_key, @space AS xlast,
*         b~erdat, b~erzet, b~ernam,
*         @sy-datum AS aedat, @sy-uzeit AS aezet, @sy-uname AS aenam
*    FROM @lt_doc AS a
*         INNER JOIN zfbt1113 AS b ON b~bukrs EQ a~bukrs
*                                 AND b~belnr EQ a~belnr
*                                 AND b~gjahr EQ a~gjahr
*                                 AND b~buzei EQ a~buzei
*   WHERE b~xlast = 'X'
*         INTO CORRESPONDING FIELDS OF TABLE @lt_zfbt1113.
*
**-- 이번 처리내역을 최종로그로 INSERT.
*  SELECT a~bukrs, a~belnr, a~gjahr,
*         ( CASE WHEN b~bukrs IS NULL OR b~bukrs = @space THEN 1 ELSE b~seq + 1 END ) AS seq,
*         'GRW' AS doc_gb,
*         @ls_zcat0230-gw_doc_no AS gw_doc_no,
*         @ls_zcat0230-piid AS piid,
*         @lv_form_key AS form_key,
*         @lv_key AS apv_key,
*         'X' AS xlast,
*         @sy-datum AS erdat, @sy-uzeit AS erzet, @sy-uname AS ernam
*    FROM @lt_doc AS a
*         LEFT OUTER JOIN zfbt1113 AS b ON b~bukrs EQ a~bukrs
*                                      AND b~belnr EQ a~belnr
*                                      AND b~gjahr EQ a~gjahr
*                                      AND b~xlast = 'X'
*         APPENDING CORRESPONDING FIELDS OF TABLE @lt_zfbt1113.
*
*
*  TRY.
*      INSERT zfbt1112 FROM TABLE @( VALUE #( FOR _s_data IN gt_ucomm
*                                          ( VALUE #( BASE CORRESPONDING #( _s_data )
*                                                    doc_gb    = 'GRW'
*                                                    gw_doc_no = ls_zcat0230-gw_doc_no
*                                                    piid      = ls_zcat0230-piid
*                                                    form_key  = lv_form_key
*                                                    apv_key   = lv_key
*                                                    erdat     = sy-datum
*                                                    erzet     = sy-uzeit
*                                                    ernam     = sy-uname ) ) ) ).
*
*      MODIFY zfbt1113 FROM TABLE lt_zfbt1113.
*
*      COMMIT WORK.
*    CATCH cx_root.
*      ROLLBACK WORK.
*      pv_error = zfi01_error.
*  ENDTRY.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_evt_user_command_gwrs
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM on_evt_user_command_gwrs .
*
*  DATA lv_form_key TYPE zeca_form_key.
*  DATA lv_drafter TYPE text12.
*  TYPES : BEGIN OF ty_plan, "계정코드와 통화를 기준으로 금액을 합산
*            name1     TYPE  lfa1-name1,  "구매처명
*            hkont     TYPE  bsik-hkont,  "계정
*            waers     TYPE  bsik-waers,  "통화키
*            dmbtr(18),  "현지통화금액
*            wrbtr(18).  "거래금액
*  TYPES : END OF ty_plan,
*  tt_plan TYPE TABLE OF ts_plan.
*
*  DATA : BEGIN OF lt_plan OCCURS 0, "계정코드와 통화를 기준으로 금액을 합산
*           hkont TYPE  bsik-hkont,  "계정
*           waers TYPE  bsik-waers,  "통화키
*           dmbtr TYPE dmbtr,  "현지통화금액
*           wrbtr TYPE wrbtr,  "거래금액
*         END OF lt_plan.
*
*  DATA : BEGIN OF lt_cnt OCCURS 0, "계정코드와 통화를 기준으로 금액을 합산
*           name1 TYPE  lfa1-name1,  "구매처명
*           hkont TYPE  bsik-hkont,  "계정
*         END OF lt_cnt.
*
*  DATA: lt_disp TYPE tt_plan,  "합산
*        ls_disp TYPE ts_plan.
*
*  DATA: lt_cell TYPE zcl_ca_conv_abap_to_html=>tt_cell_value,
*        lv_rows TYPE i.
*
*  DATA: lt_html   TYPE soli_tab,
*        lt_text   TYPE TABLE OF text100,
*        lv_reason TYPE string.
*
*  DATA lt_fcat  TYPE lvc_t_fcat.
*  DATA ls_fcat  TYPE lvc_s_fcat.
*
*  DATA : lt_merge TYPE zcl_ca_approval=>tt_merge_line.
*
**. 미지정 점검 후,  선택 라인 처리
*  PERFORM check_line USING gv_chk.
*  CHECK gv_chk IS INITIAL.
*
*  grf_grid->get_grid( )->get_selected_rows( IMPORTING et_index_rows = DATA(lt_index) ).
*  DELETE lt_index WHERE rowtype IS NOT INITIAL.
*  gt_ucomm = VALUE #( FOR ls_row IN lt_index ( VALUE #( gt_disp[ ls_row-index ] OPTIONAL ) ) ).
*
*  CASE sy-uname.
*    WHEN 'CON_TR03'.
*      lv_drafter = '240403'.
*    WHEN 'CON_FI01'.
*      lv_drafter = '240402'.
*    WHEN OTHERS.
*      lv_drafter = 'superadmin'.
*  ENDCASE.
*
*  PERFORM make_field TABLES lt_fcat USING 'SEQ'    space       'L' '2'.
*  PERFORM make_field TABLES lt_fcat USING 'NAME1' '공급업체명' 'L' '30'.
*  PERFORM make_field TABLES lt_fcat USING 'TXT20' '계정코드명' 'L' '15'.
*  PERFORM make_field TABLES lt_fcat USING 'DMBTR' '금액'       'R' '18'.
*  PERFORM make_field TABLES lt_fcat USING 'WRBTR' '금액(외화)' 'R' '18'.
*
**PERFORM set_gwrs TABLES lt_plan lt_cnt lt_disp.
*
*  LOOP AT gt_ucomm INTO gs_ucomm.
*    MOVE-CORRESPONDING gs_ucomm TO lt_plan.
*    COLLECT lt_plan.
*
*    MOVE-CORRESPONDING gs_ucomm TO lt_cnt.
*    COLLECT lt_cnt.
*  ENDLOOP.
*
*  DATA lv_cnt(2).
*  DATA lv_dmbtr TYPE dmbtr.
*  LOOP AT lt_plan.
*    MOVE-CORRESPONDING lt_plan TO ls_disp.
*    ls_disp-wrbtr = COND #( WHEN lt_plan-waers <> 'KRW' AND lt_plan-wrbtr IS NOT INITIAL THEN |{ lt_plan-wrbtr CURRENCY   = lt_plan-waers NUMBER = ENVIRONMENT }| ELSE space ).
*    IF ls_disp-wrbtr IS NOT INITIAL.
*      ls_disp-wrbtr = lt_plan-waers && ls_disp-wrbtr.
*    ENDIF.
*    ls_disp-dmbtr = COND #( WHEN lt_plan-waers = 'KRW' AND lt_plan-dmbtr IS NOT INITIAL THEN |{ lt_plan-dmbtr CURRENCY   = lt_plan-waers NUMBER = ENVIRONMENT }| ELSE space ).
*    "합계
*    IF lt_plan-waers = 'KRW'.
*      lv_dmbtr = lv_dmbtr + lt_plan-dmbtr.
*    ENDIF.
*    READ TABLE gt_ucomm INTO gs_ucomm WITH KEY hkont = lt_plan-hkont.
*    IF sy-subrc = 0.
*
*      ls_disp-name1 = gs_ucomm-name1 && '외' && lv_cnt && '건'.
*      ls_disp-txt20 = gs_ucomm-txt20.  "계정명
*      lv_rows += 1.
*      ls_disp-seq = lv_rows.
*      APPEND ls_disp TO lt_disp. CLEAR: ls_disp.
*    ENDIF.
*  ENDLOOP.
*
*  lt_merge = VALUE #( ( index     = CONV #( lines( lt_disp ) + 1 )
*                        fieldname = 'DMBTR'
*                        value     = |{ lv_dmbtr CURRENCY = 'KRW' NUMBER = ENVIRONMENT }|
*                        name      = space
*                        style     = VALUE #( text_align = 'right' ) ) ).
*
*  IF lt_plan[] IS NOT INITIAL.
*    INSERT LINES OF zcl_ca_approval=>conv_table_contents(
*                      it_data        = lt_disp
*                      it_fcat        = lt_fcat
*                      iv_table_title = '계정별 합산'
*                      iv_relative_width = abap_on
*                      it_merge_lines = lt_merge
*                      ) INTO TABLE lt_html.
*  ENDIF.
*
*  DATA: lv_status TYPE zeca_status,
*        lv_key    TYPE zeca_apv_key,
*        lv_msg    TYPE zeca_message.
*
*  lv_form_key = 'WF_SAP_DAILY_EXPENSE_PLAN'.
*  call function 'ZCA_GW_APPROVAL_REQUEST'
*    EXPORTING
*      iv_module   = 'TR'
*      iv_form_key = lv_form_key    "결재품의문 양식키
*      iv_drafter  = lv_drafter
*    IMPORTING
*      ev_status   = lv_status
*      ev_message  = lv_msg
*      ev_apv_key  = lv_key
*    TABLES
*      it_body     = lt_html.
*
*
**lock object 해제 처리( 전자결재 수행결과와 상관없이 lock 삭제함 )
*
*
**8. 처리결과를 ZFBT1112 및 ZFBT1113 에 반영한다.
*  DATA(lv_error) = zfi01_error.
*  IF lv_status = 'S'.
*    PERFORM insert_table USING lv_form_key lv_key
*                         CHANGING lv_error.
*
*    IF lv_error = zfi01_error.
*      MESSAGE s000 DISPLAY LIKE zfb01_error WITH '테이블 ZFBT1112 Insert 오류'.
*    ENDIF.
*  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_evt_user_command_down
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM on_evt_user_command_down .

*  DATA : BEGIN OF lt_plan_d OCCURS 0,
*           zuonr     TYPE  bsik-zuonr,
*           zlsch     TYPE  bsik-zlsch,
*           waers     TYPE  bsik-waers,  "통화키
*           dmbtr(18),  "현지통화금액
*           wrbtr(18),  "거래금액
*         END OF lt_plan_d.
*  DATA : BEGIN OF lt_sum OCCURS 0,
*           zlsch TYPE  bsik-zlsch,
*           waers TYPE  bsik-waers,  "통화키
*           dmbtr TYPE  bsik-dmbtr,  "현지통화금액
*         END OF lt_sum.
*
*  DATA : lv_row_b TYPE i,
*         lv_row_d TYPE i,
*         lv_row_e TYPE i,
*         lv_row_f TYPE i,
*         lv_row_g TYPE i,
*         lv_row_h TYPE i,
*         lv_row_t TYPE i.
*
**  DATA: lt_cell TYPE zcl_ca_conv_abap_to_html=>tt_cell_value,
**        lv_rows TYPE i.
*
*  DATA: lt_disp_b TYPE tt_xlsx,  "원화이체
*        lt_disp_d TYPE tt_xlsx,  "가상계좌
*        lt_disp_e TYPE tt_xlsx,  "임직원지급
*        lt_disp_f TYPE tt_xlsx,  "법인카드
*        lt_disp_g TYPE tt_xlsx,  "지로납부
*        lt_disp_h TYPE tt_xlsx,  "자동이체
*        lt_disp_t TYPE tt_xlsx,  "해외송금
*        ls_dispd  TYPE ts_xlsx.
*
*  DATA: lt_xlsx    TYPE TABLE OF ts_xlsx,
*        lt_fcat    TYPE lvc_t_fcat,
**        lt_merge   TYPE zcl_ca_excel_adapter=>tt_mergelist,
**        lt_header  TYPE zcl_ca_excel_adapter=>tt_header_table,
**        lt_headers TYPE zcl_ca_excel_adapter=>tt_header_table,
*        lv_fr_idx  TYPE i,
*        lv_to_idx  TYPE i.
*  DATA: lt_sheets TYPE zcl_ca_excel_adapter=>tt_sheet_set.
*
**. 미지정 점검 후,  선택 라인 처리
*  PERFORM check_line USING gv_chk.
*  CHECK gv_chk IS INITIAL.
*
*  grf_grid->get_grid( )->get_selected_rows( IMPORTING et_index_rows = DATA(lt_index) ).
*  DELETE lt_index WHERE rowtype IS NOT INITIAL.
*  gt_ucomm = VALUE #( FOR ls_row IN lt_index
*  ( VALUE #( gt_disp[ ls_row-index ] OPTIONAL ) ) ).
*
****G/W 승인요청(합산) 내역
*  DATA: lt_itab TYPE TABLE OF ts_xlsxs.
*
*  DATA : BEGIN OF lt_plan OCCURS 0, "계정코드와 통화를 기준으로 금액을 합산
*           hkont TYPE  bsik-hkont,  "계정
*           waers TYPE  bsik-waers,  "통화키
*           dmbtr TYPE dmbtr,  "현지통화금액
*           wrbtr TYPE wrbtr,  "거래금액
*         END OF lt_plan.
*
*  DATA : BEGIN OF lt_cnt OCCURS 0, "계정코드와 통화를 기준으로 금액을 합산
*           name1 TYPE  lfa1-name1,  "구매처명
*           hkont TYPE  bsik-hkont,  "계정
*         END OF lt_cnt.
*
*  TYPES : BEGIN OF ts_plan, "계정코드와 통화를 기준으로 금액을 합산
*            seq,
*            name1     TYPE  lfa1-name1,  "구매처명
*            txt20     TYPE  skat-txt20,  "계정명
*            waers     TYPE  bsik-waers,  "통화키
*            dmbtr(18),  "현지통화금액
*            wrbtr(18).  "거래금액
*  TYPES : END OF ts_plan,
*  tt_plan TYPE TABLE OF ts_plan.
*
*  DATA: lt_disp TYPE tt_plan,  "합산
*        ls_disp TYPE ts_plan.
*
*  LOOP AT gt_ucomm INTO gs_ucomm.
*    MOVE-CORRESPONDING gs_ucomm TO lt_plan.
*    COLLECT lt_plan.
*
*    MOVE-CORRESPONDING gs_ucomm TO lt_cnt.
*    COLLECT lt_cnt.
*  ENDLOOP.
*
*  DATA lv_cnt(2).
*  DATA lv_dmbtr TYPE dmbtr.
*  LOOP AT lt_plan.
*    MOVE-CORRESPONDING lt_plan TO ls_disp.
*    ls_disp-wrbtr = COND #( WHEN lt_plan-waers <> 'KRW' AND lt_plan-wrbtr IS NOT INITIAL THEN |{ lt_plan-wrbtr CURRENCY   = lt_plan-waers NUMBER = ENVIRONMENT }| ELSE space ).
*    IF ls_disp-wrbtr IS NOT INITIAL.
*      ls_disp-wrbtr = lt_plan-waers && ls_disp-wrbtr.
*    ENDIF.
*    ls_disp-dmbtr = COND #( WHEN lt_plan-waers = 'KRW' AND lt_plan-dmbtr IS NOT INITIAL THEN |{ lt_plan-dmbtr CURRENCY   = lt_plan-waers NUMBER = ENVIRONMENT }| ELSE space ).
*    "합계
*    IF lt_plan-waers = 'KRW'.
*      lv_dmbtr = lv_dmbtr + lt_plan-dmbtr.
*    ENDIF.
*    READ TABLE gt_ucomm INTO gs_ucomm WITH KEY hkont = lt_plan-hkont.
*    IF sy-subrc = 0.
*      ls_disp-name1 = gs_ucomm-name1 && '외' && lv_cnt && '건'.
*      ls_disp-txt20 = gs_ucomm-txt20.  "계정명
*      lv_rows += 1.
*      ls_disp-seq = lv_rows.
*      APPEND ls_disp TO lt_disp. CLEAR ls_disp.
*    ENDIF.
*  ENDLOOP.
*************************************************************
*
*  LOOP AT gt_ucomm INTO gs_ucomm.
*    MOVE-CORRESPONDING gs_ucomm TO lt_plan_d.
*    lt_plan_d-wrbtr = COND #( WHEN gs_ucomm-wrbtr IS INITIAL THEN space ELSE |{ gs_ucomm-wrbtr CURRENCY   = gs_ucomm-waers NUMBER = ENVIRONMENT }| ).
*    lt_plan_d-dmbtr = COND #( WHEN gs_ucomm-dmbtr IS INITIAL THEN space ELSE |{ gs_ucomm-dmbtr CURRENCY   = gs_t001-waers NUMBER = ENVIRONMENT }| ).
*    COLLECT lt_plan_d.
*
*    MOVE-CORRESPONDING gs_ucomm TO lt_sum.
*    COLLECT lt_sum.
*  ENDLOOP.
*
*  LOOP AT lt_plan_d.
*    MOVE-CORRESPONDING lt_plan_d TO ls_dispd.
*    READ TABLE gt_ucomm INTO gs_ucomm WITH KEY zuonr = lt_plan_d-zuonr.
*    IF sy-subrc = 0.
*      ls_dispd-lifnr     = gs_ucomm-lifnr.  "구매처
*      ls_dispd-name1     = gs_ucomm-name1.  "구매처명
*      ls_dispd-txt20     = gs_ucomm-txt20.  "계정명
*      ls_dispd-banka     = gs_ucomm-banka.   "입금은행명
*      ls_dispd-bankl     = gs_ucomm-bankl.   "은행 국가 키
*      ls_dispd-bankn     = gs_ucomm-bankn.   "은행 계정 번호
*      ls_dispd-zfb_bankn = gs_ucomm-zfb_bankn.  "입금계좌
*      ls_dispd-sgtxt     = gs_ucomm-sgtxt.  "적요
*    ENDIF.
*    CASE lt_plan_d-zlsch.
*      WHEN 'B'.
*        lv_row_b += 1.
*        ls_dispd-seq = lv_row_b.
*        APPEND ls_dispd TO lt_disp_b. CLEAR ls_dispd.
*      WHEN 'D'.
*        lv_row_d += 1.
*        ls_dispd-seq = lv_row_d.
*        APPEND ls_dispd TO lt_disp_d. CLEAR ls_dispd.
*      WHEN 'E'.
*        lv_row_e += 1.
*        ls_dispd-seq = lv_row_e.
*        APPEND ls_dispd TO lt_disp_e. CLEAR ls_dispd.
*      WHEN 'F'.
*        lv_row_f += 1.
*        ls_dispd-seq = lv_row_f.
*        APPEND ls_dispd TO lt_disp_f. CLEAR ls_dispd.
*      WHEN 'G'.
*        lv_row_g += 1.
*        ls_dispd-seq = lv_row_g.
*        APPEND ls_dispd TO lt_disp_g. CLEAR ls_dispd.
*      WHEN 'H'.
*        lv_row_h += 1.
*        ls_dispd-seq = lv_row_h.
*        APPEND ls_dispd TO lt_disp_h. CLEAR ls_dispd.
*      WHEN 'T'.
*        lv_row_t += 1.
*        ls_dispd-seq = lv_row_t.
*        APPEND ls_dispd TO lt_disp_t. CLEAR ls_dispd.
*    ENDCASE.
*  ENDLOOP.
*
*
*  lt_header = VALUE #( FOR wa IN ZCL_CA_GRID_TOOL=>get_fieldcatalog( io_object = lt_xlsx ) INDEX INTO _v_idx
*                      ( field_name         = SWITCH #( wa-fieldname WHEN 'LIFNR'   THEN TEXT-h01
*                                                                    WHEN 'NAME1'   THEN TEXT-h02
*                                                                    WHEN 'TXT20'   THEN TEXT-h03
*                                                                    WHEN 'BANKA'   THEN TEXT-h04
*                                                                    WHEN 'BANKL'   THEN TEXT-h05
*                                                                    WHEN 'BANKN'   THEN TEXT-h06
*                                                                    WHEN 'DMBTR'   THEN TEXT-h07
*                                                                    WHEN 'WRBTR'   THEN TEXT-h08
*                                                                    WHEN 'SGTXT'   THEN TEXT-h09
*                                                                                   ELSE wa-reptext )
*                        color_index        = 14                                                    ) ).
*
*  lt_headers = VALUE #( FOR wa1 IN ZCL_CA_GRID_TOOL=>get_fieldcatalog( io_object = lt_itab ) INDEX INTO _v_idx1
*                      ( field_name         = SWITCH #( wa1-fieldname WHEN 'NAME1'   THEN TEXT-h02
*                                                                     WHEN 'TXT20'   THEN TEXT-h03
*                                                                     WHEN 'DMBTR'   THEN TEXT-h07
*                                                                     WHEN 'WRBTR'   THEN TEXT-h08
*                                                                                    ELSE wa1-reptext )
*                        color_index        = 14                                                      ) ).
*
*  IF lt_disp[] IS NOT INITIAL.
*    APPEND VALUE #( sheet_name     = 'G/W 승인요청(합산)'
*                    t_data         = REF #( lt_disp )
*                    t_header       = lt_headers )  TO lt_sheets.
*  ENDIF.
*
*  IF lt_disp_b[] IS NOT INITIAL.
*    APPEND VALUE #( sheet_name     = '원화이체'
*                    t_data         = REF #( lt_disp_b )
*                    t_header       = lt_header )  TO lt_sheets.
*  ENDIF.
*
*  IF lt_disp_d[] IS NOT INITIAL.
*    APPEND VALUE #( sheet_name     = '가상계좌'
*                    t_data         = REF #( lt_disp_d )
*                    t_header       = lt_header )  TO lt_sheets.
*  ENDIF.
*
*  IF lt_disp_e[] IS NOT INITIAL.
*    APPEND VALUE #( sheet_name     = '임직원지급'
*                    t_data         = REF #( lt_disp_e )
*                    t_header       = lt_header )  TO lt_sheets.
*  ENDIF.
*
*  IF lt_disp_f[] IS NOT INITIAL.
*    APPEND VALUE #( sheet_name     = '법인카드'
*                    t_data         = REF #( lt_disp_f )
*                    t_header       = lt_header )  TO lt_sheets.
*  ENDIF.
*
*  IF lt_disp_g[] IS NOT INITIAL.
*    APPEND VALUE #( sheet_name     = '지로납부'
*                    t_data         = REF #( lt_disp_g )
*                    t_header       = lt_header )  TO lt_sheets.
*  ENDIF.
*
*  IF lt_disp_h[] IS NOT INITIAL.
*    APPEND VALUE #( sheet_name     = '자동이체'
*                    t_data         = REF #( lt_disp_h )
*                    t_header       = lt_header )  TO lt_sheets.
*  ENDIF.
*
*  IF lt_disp_t[] IS NOT INITIAL.
*    APPEND VALUE #( sheet_name     = '해외송금'
*                    t_data         = REF #( lt_disp_t )
*                    t_header       = lt_header )  TO lt_sheets.
*  ENDIF.
*
*  grf_grid->arf_excel_adapter->download_to_multi_sheets(
*    it_sheets      = lt_sheets
*    iv_file_name   = CONV #( TEXT-t01 && zca01_underscore && sy-datum && sy-uzeit )
*    iv_with_icon   = abap_on
*    iv_border      = abap_on  ).

ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_rebzg_col
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> PS_DISP
*&---------------------------------------------------------------------*
FORM set_rebzg_col  USING    ps_disp TYPE ts_disp.

*.
  DATA: ls_disp  TYPE ts_disp,
        lv_lifnr TYPE lifnr.

*. 공통 정보
  lv_lifnr              = |{ ps_disp-lifnr ALPHA = OUT }|.
  ps_disp-zfb_pay_zuonr = ps_disp-zlsch && lv_lifnr && ps_disp-bvtyp.


*.
  IF ps_disp-rebzg IS INITIAL OR
     ( ps_disp-belnr = ps_disp-rebzg AND
       ps_disp-gjahr = ps_disp-rebzj AND
       ps_disp-rebzz = ps_disp-rebzz ).

    CASE ps_disp-shkzg.
        "AP 항목에 대한 지정 처리
      WHEN zfb01_h.
        ps_disp-ap_gubun      = gc_ap.
        ps_disp-rebzg     = ps_disp-belnr.
        ps_disp-rebzj     = ps_disp-budat+0(4).
        ps_disp-rebzz     = ps_disp-buzei.

        "차변 미결항목 지정 처리
      WHEN zfb01_s.
        ps_disp-ap_gubun      = gc_dr.   "차변미결
        ps_disp-rebzg     = ps_disp-belnr.
        ps_disp-rebzj     = ps_disp-budat+0(4).
        ps_disp-rebzz     = ps_disp-buzei.

        "지급참조 검증 후, 미확정인 경우 Clear 처리
        IF ps_disp-kidno IS NOT INITIAL.
          SELECT SINGLE kidno INTO @DATA(lv_kidno)
            FROM zcfbt1110
           WHERE bukrs = @pa_bukrs
             AND belnr = @ps_disp-belnr
             AND gjahr = @ps_disp-gjahr
             AND buzei = @ps_disp-buzei.

          IF sy-subrc NE 0.
            CLEAR ps_disp-kidno.
          ENDIF.
        ENDIF.

    ENDCASE.

* -- 송장참조에 해당 하는 값으로 지정 처리
  ELSE.
    CLEAR ls_disp.
    READ TABLE gt_disp INTO ls_disp WITH KEY bukrs = ps_disp-bukrs
                                             belnr = ps_disp-rebzg
                                             gjahr = ps_disp-rebzj
                                             buzei = ps_disp-rebzz.

    IF sy-subrc = 0.
      ps_disp-ap_gubun  = gc_cm.

      ps_disp-kidno     = ls_disp-kidno.      "집행예정일
      ps_disp-zlsch     = ls_disp-zlsch.      "지급방법
      ps_disp-zterm     = ls_disp-zterm.      "지급조건
      ps_disp-text1     = ls_disp-text1.      "지급조건명
      ps_disp-netdt     = ls_disp-netdt.      "만기일
      ps_disp-bvtyp     = ls_disp-bvtyp.      "파트너은행유형
      ps_disp-banks     = ls_disp-banks.      "은행국가키
      ps_disp-bankl     = ls_disp-bankl.      "입금은행
      ps_disp-banka     = ls_disp-banka.      "은행명
      ps_disp-bankn     = ls_disp-bankn.      "계좌번호
      ps_disp-bkref     = ls_disp-bkref.      "계좌참조사항
      ps_disp-zfb_bankn = ls_disp-zfb_bankn.  "입금계좌
      ps_disp-koinh     = ls_disp-koinh.      "예금주
      ps_disp-depositor = ls_disp-depositor.  "예금주명 조회
    ENDIF.

  ENDIF.



ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_rebzg_inv
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> PS_DISP
*&---------------------------------------------------------------------*
FORM set_rebzg_inv  USING    ps_disp TYPE ts_disp.

*.
  DATA: ls_disp TYPE ts_disp.

  "-- 지급대상
  IF ps_disp-bschl = '31' AND
     ( ps_disp-rebzg IS INITIAL OR ( ps_disp-belnr = ps_disp-rebzg AND
                                     ps_disp-gjahr = ps_disp-rebzj AND
                                     ps_disp-rebzz = ps_disp-rebzz ) ).
    "AP 항목에 대한 지정 처리
    ps_disp-ap_gubun      = gc_ap.
    ps_disp-zfb_pay_zuonr = |{ ps_disp-zlsch && ps_disp-belnr &&
                               ps_disp-gjahr && ps_disp-buzei }|.

    ps_disp-rebzg = ps_disp-belnr.
    ps_disp-rebzj = ps_disp-budat+0(4).
    ps_disp-rebzz = ps_disp-buzei.


    "-- 송장참조에 해당 하는 값으로 지정 처리
  ELSE.
    CLEAR ls_disp.
    READ TABLE gt_disp INTO ls_disp WITH KEY bukrs = ps_disp-bukrs
                                             belnr = ps_disp-rebzg
                                             gjahr = ps_disp-rebzj
                                             buzei = ps_disp-rebzz.

    IF sy-subrc = 0.
      ps_disp-ap_gubun      = gc_cm.
      ps_disp-zfb_pay_zuonr = |{ ls_disp-zlsch && ls_disp-belnr &&
                                 ls_disp-gjahr && ls_disp-buzei }|.

      ps_disp-zlsch     = ls_disp-zlsch.      "지급방법
      ps_disp-zterm     = ls_disp-zterm.      "지급조건
      ps_disp-text1     = ls_disp-text1.      "지급조건명
      ps_disp-netdt     = ls_disp-netdt.      "만기일
      ps_disp-bvtyp     = ls_disp-bvtyp.      "파트너은행유형
      ps_disp-banks     = ls_disp-banks.      "은행국가키
      ps_disp-bankl     = ls_disp-bankl.      "입금은행
      ps_disp-banka     = ls_disp-banka.      "은행명
      ps_disp-bankn     = ls_disp-bankn.      "계좌번호
      ps_disp-bkref     = ls_disp-bkref.      "계좌참조사항
      ps_disp-zfb_bankn = ls_disp-zfb_bankn.  "입금계좌
      ps_disp-koinh     = ls_disp-koinh.      "예금주
      ps_disp-depositor = ls_disp-depositor.  "예금주명 조회

    ELSE.
      ps_disp-ap_gubun  = gc_ex.
      ps_disp-status    = icon_no_status.
      ps_disp-msg       = TEXT-m01.
      "마이너스 채무 미결항목은 채무상계 처리가 선행되어야 합니다.

    ENDIF.

  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form ON_EVT_USER_COMMAND_PYEXC
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM ON_EVT_USER_COMMAND_PYEXC .


  DATA: lv_idx        TYPE sy-tabix.
  DATA: ls_body       TYPE zcl_ca_if_log=>ts_vanacct,
        ls_return     TYPE zccas_if_return,
        ls_api_result TYPE zcl_ca_if_log=>ts_acct_return.
  DATA: lv_suc_cnt TYPE i,
        lv_err_cnt TYPE i.
  DATA: lv_trxamt     TYPE char13.
  DATA: LT_ZCFIT0040  LIKE ZCFIT0040 OCCURS 0 WITH HEADER LINE.


*.
  CLEAR: gv_chk, gs_ucomm, gt_ucomm[].

*. 미지정 점검 후,  선택 라인 처리
  PERFORM check_line USING gv_chk.
  CHECK gv_chk IS INITIAL.

  grf_grid->get_grid( )->get_selected_rows( IMPORTING et_index_rows = DATA(lt_index) ).
  DELETE lt_index WHERE rowtype IS NOT INITIAL.
  gt_ucomm = VALUE #( FOR ls_row IN lt_index ( VALUE #( gt_disp[ ls_row-index ] OPTIONAL ) ) ).



** API 호출 방식으로 변경
  LOOP AT gt_ucomm INTO DATA(ls_data).


    CLEAR: LT_ZCFIT0040, LT_ZCFIT0040[].
    "예금주조회 결과 ALV 반영
    LOOP AT gt_disp INTO DATA(ls_disp)
      WHERE BUKRS EQ LS_DATA-BUKRS
        AND GJAHR EQ LS_DATA-GJAHR
        AND BELNR EQ LS_DATA-BELNR.

      CLEAR lv_idx.
      lv_idx = sy-tabix.

      LT_ZCFIT0040-BUKRS = LS_DATA-BUKRS.
      LT_ZCFIT0040-GJAHR = LS_DATA-GJAHR.
      LT_ZCFIT0040-BELNR = LS_DATA-BELNR.
      APPEND LT_ZCFIT0040.

**      MODIFY gt_disp FROM ls_disp INDEX lv_idx.

      DELETE GT_DISP WHERE BUKRS = LS_DATA-BUKRS
                       AND GJAHR = LS_DATA-GJAHR
                       AND BELNR = LS_DATA-BELNR.
    ENDLOOP.

  ENDLOOP.


  IF LT_ZCFIT0040[] IS NOT INITIAL.
    MODIFY ZCFIT0040 FROM LT_ZCFIT0040.
  ENDIF.


  DATA(lv_tot_cnt) = lv_suc_cnt + lv_err_cnt.
  DATA(lv_text) = |{ '총 요청건수(' && lv_tot_cnt && '건) 중 (' &&
                     lv_suc_cnt &&
                     '건)의 데이터가 제외되었습니다.' }|.
  MESSAGE s000 WITH lv_text.

  grf_grid->get_grid( )->refresh_table_display( ).


ENDFORM.
