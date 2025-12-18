*&---------------------------------------------------------------------*
*& Include          ZFBC3020F01
*&---------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*& Form initialization
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM initialization .

*. 거래일자 Defaut 값 지정
  APPEND VALUE #( sign   = zfb01_i
                  option = 'BT'
                  low    = sy-datum - 1
                  high   = sy-datum )  TO so_date.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form create_obj
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM create_obj .

  grf_util = NEW ZCL_CA_UTIL( ).
  grf_grid = NEW lcl_ca_grid_tool( ).


ENDFORM.
*&---------------------------------------------------------------------*
*& Form check_authority
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM check_authority .

*.
  ZCL_CA_UTIL=>authority_check( EXPORTING iv_bukrs = pa_bukrs
                                 RECEIVING rv_subrc = DATA(lv_subrc) ).
  IF lv_subrc NE 0.
    LEAVE PROGRAM.
  ELSE.
    CLEAR gs_t001.
    SELECT SINGLE *
      FROM t001
      INTO gs_t001
     WHERE bukrs = pa_bukrs.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_data
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM get_data .

*.
  DATA: ls_bank LIKE LINE OF gt_bank,
        ls_disp TYPE ts_disp.


*.
  SELECT a~bukrs,
         a~if_trc_id,
         a~if_item_no,
         a~bankcd,
         t~banka,
         a~acct_no,
         a~currcd,
         CAST( a~tran_date AS DATS )         AS tran_date,
         CAST( a~tran_time AS TIMS )         AS tran_time,
         CAST( a~in_bal    AS CURR( 23,2 ) ) AS in_bal,
         CAST( a~out_bal   AS CURR( 23,2 ) ) AS out_bal,
         CAST( a~tran_bal  AS CURR( 23,2 ) ) AS tran_bal,
         a~jukyo,
         a~tran_des,
         a~tran_dep,
         a~tran_gb,
         a~tran_gb_nm,
         a~zfb_bstat,
         a~dbtabname,
         a~belnr,
         a~gjahr,
         b~augbl,
         b~augdt,
         a~message
    FROM zCfbt1020  AS a LEFT OUTER JOIN bsas_view AS b
                                     ON a~bukrs  = b~bukrs
                                    AND a~belnr  = b~belnr
                                    AND a~gjahr  = b~gjahr
                        LEFT OUTER JOIN bnka      AS t
                                     ON a~bankcd = t~bankl
   WHERE a~bukrs     EQ @pa_bukrs
     AND a~bankcd    IN @so_bank
     AND a~acct_no   IN @so_acct
     AND a~currcd    IN @so_curr
     AND a~tran_date IN @so_date
     AND a~tran_gb   IN @gr_chk
   ORDER BY tran_date DESCENDING,
            tran_time DESCENDING
    INTO TABLE @DATA(lt_data).

  IF lt_data[] IS INITIAL.
    MESSAGE s003 DISPLAY LIKE zfb01_e.
    EXIT.
  ENDIF.


*-- 데이터 가공
  LOOP AT lt_data INTO DATA(ls_data).
    MOVE-CORRESPONDING ls_data TO ls_disp.

    DATA(lv_idx) = sy-tabix.

    "금액 변환
    PERFORM conv_amount_sap USING ls_disp-currcd ls_disp-in_bal.
    PERFORM conv_amount_sap USING ls_disp-currcd ls_disp-out_bal.
    PERFORM conv_amount_sap USING ls_disp-currcd ls_disp-tran_bal.

    "펌뱅킹 계좌정보, 상태 정보 지정
    PERFORM set_zfb_acct USING ls_disp.

    "ALV Data 적재
    APPEND ls_disp TO gt_disp.
    CLEAR: ls_disp, ls_bank.

  ENDLOOP.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form check_lines
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM check_lines  USING pt_rows TYPE lvc_t_row
                        pv_chk.

  DATA ls_disp LIKE gs_disp.

  grf_grid->get_grid( )->get_selected_rows( IMPORTING et_index_rows = pt_rows ).

  TRY.
      ls_disp = CORRESPONDING #( gt_disp[ pt_rows[ 1 ]-index ] ).
    CATCH cx_root.
      MESSAGE s013 DISPLAY LIKE zfb01_warning.  "선택된 항목이 없습니다
      pv_chk = abap_true.
  ENDTRY.

  CLEAR : gt_data, gt_data[].
  DELETE pt_rows WHERE rowtype IS NOT INITIAL.
  gt_data = VALUE #( FOR ls_row IN pt_rows ( VALUE #( gt_disp[ ls_row-index ] OPTIONAL ) ) ).

ENDFORM.
*&---------------------------------------------------------------------*
*& Form lock_program
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM lock_program .

  IF ZCL_CA_UTIL=>process_lock( iv_job = |{ sy-cprog }_{ COND #( WHEN pa_bukrs IS INITIAL THEN '@@' ELSE pa_bukrs ) }| ) IS INITIAL.

  ELSE.
    gv_exit = abap_on.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form umlock_program
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM umlock_program .


  ZCL_CA_UTIL=>process_lock( iv_mode = zca01_d
                             iv_job = |{ sy-cprog }_{ COND #( WHEN pa_bukrs IS INITIAL THEN '@@' ELSE pa_bukrs ) }| ).

ENDFORM.
*&---------------------------------------------------------------------*
*& Form make_document
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM make_document USING  pt_rows TYPE lvc_t_row.

*.
  DATA: ls_disp TYPE ts_disp.
  DATA: lv_bp    TYPE bu_partner,
        lv_hkont TYPE hkont.
  DATA: lv_chk(1),
        lv_wrbtr(16).



*-- 전표 처리
  LOOP AT pt_rows INTO DATA(ls_row).

    CLEAR: ls_disp, lv_chk.
    ls_disp = gt_disp[ ls_row-index ].

    "Go-Live 기준일자 점검
    IF sy-sysid = 'PRD' AND
       ls_disp-tran_date < '20251001'.
      CONTINUE.
    ENDIF.

    "계정코드 추출
    READ TABLE gt_bank INTO DATA(ls_bank)
          WITH KEY  bankl     = ls_disp-bankcd
                    zfb_bankn = ls_disp-acct_no
                    waers     = ls_disp-currcd.

    IF sy-subrc NE 0.
      lv_chk = zfb01_error.
      ls_disp-status  = icon_led_red.
      MESSAGE i009 INTO ls_disp-message.
    ENDIF.

    "전표 구성
    IF lv_chk IS INITIAL.

      CASE ls_disp-tran_gb.
        WHEN '1'.  "입금

          WRITE ls_disp-in_bal TO lv_wrbtr       LEFT-JUSTIFIED
                         CURRENCY ls_disp-currcd NO-GAP.

          "BKPF
          APPEND VALUE #( tcode = 'FB01'
                          bukrs = pa_bukrs
                          blart = 'K5'    "입금전표
                          waers = ls_disp-currcd
                          bktxt = '입금:' && ls_disp-tran_date
                          budat = ls_disp-tran_date
                          bldat = ls_disp-tran_date )  TO gt_bbkpf.

          "LINE : 예금
          APPEND VALUE #( newbs = '40'
                          newko = ls_bank-hkont
                          wrbtr = lv_wrbtr
                          valut = ls_disp-tran_date
                          zuonr = ls_disp-tran_date &&
                                  ls_disp-tran_time
                          sgtxt = ls_disp-jukyo ) TO gt_bbseg.

          "LINE : 입금가계정
          APPEND VALUE #( newbs = '50'
                          newko = ls_bank-zhkont_in
                          wrbtr = lv_wrbtr
                          zuonr = ls_disp-tran_date &&
                                  ls_disp-tran_time
                          sgtxt = ls_disp-jukyo ) TO gt_bbseg.

        WHEN '2'.  "출금

          WRITE ls_disp-out_bal TO lv_wrbtr       LEFT-JUSTIFIED
                          CURRENCY ls_disp-currcd NO-GAP.

          "BKPF
          APPEND VALUE #( tcode = 'FB01'
                          bukrs = pa_bukrs
                          blart = 'K6'    "출금전표
                          waers = ls_disp-currcd
                          bktxt = '출금:' && ls_disp-tran_date
                          budat = ls_disp-tran_date
                          bldat = ls_disp-tran_date )  TO gt_bbkpf.

          "LINE : 예금
          APPEND VALUE #( newbs = '50'
                          newko = ls_bank-hkont
                          wrbtr = lv_wrbtr
                          valut = ls_disp-tran_date
                          zuonr = ls_disp-tran_date &&
                                  ls_disp-tran_time
                          sgtxt = ls_disp-jukyo ) TO gt_bbseg.

          "LINE : 출금가계정
          APPEND VALUE #( newbs = '40'
                          newko = ls_bank-zhkont_out
                          wrbtr = lv_wrbtr
                          zuonr = ls_disp-tran_date &&
                                  ls_disp-tran_time
                          sgtxt = ls_disp-jukyo ) TO gt_bbseg.
      ENDCASE.



    CALL FUNCTION 'ZCFI_DOCUMENT_POSTING'
     EXPORTING
       I_POST_TYPE       = 'C'
       I_BDC_MODE        = P_BDCMD
*       I_MESSAGE         = 'X'
*       I_SET_OFF         =
*       I_XSIMU           =
*     IMPORTING
*       E_BUKRS           =
*       E_BELNR           =
*       E_GJAHR           =
*       E_MSG             =
      TABLES
        T_BBKPF           = GT_BBKPF
        T_BBSEG           = GT_BBSEG
*       T_BBTAX           =
*       T_BWITH           =
*       T_BSELK           =
*       T_BSELP           =
*       T_BSELP2          =
       T_MESSTAB         = GT_MSG
              .


      READ TABLE gt_msg INTO DATA(ls_msg) WITH KEY msgid = 'F5' msgty = 'S' msgno = '312'.
      IF sy-subrc = 0.  "전표생성
        "전표가 성공인 경우,
        PERFORM make_message USING ls_msg CHANGING ls_disp-message.

        ls_disp-belnr  = ls_msg-msgv1.
        ls_disp-status = icon_led_yellow.

        "zCfbt1020 테이블에서 해당하는 아래의 필드 값에 대해 update 처리
        UPDATE zCfbt1020 SET zfb_bstat = zfb01_c
                            belnr     = ls_disp-belnr
                            gjahr     = ls_disp-tran_date(4)
                            message   = ls_disp-message
                            aedat     = sy-datum
                            aezet     = sy-uzeit
                            aenam     = sy-uname
                      WHERE bukrs          = pa_bukrs
                        AND if_trc_id      = ls_disp-if_trc_id
                        AND if_item_no     = ls_disp-if_item_no
                        AND bankcd         = ls_disp-bankcd
                        AND acct_no        = ls_disp-acct_no
                        AND currcd         = ls_disp-currcd.

        COMMIT WORK.

      ELSE.
        "전표가 실패인 경우, 전표 처리 결과 메시지 구성
        READ TABLE gt_msg INTO ls_msg WITH KEY msgty = 'E'.
        IF sy-subrc = 0.
          PERFORM make_message USING ls_msg CHANGING ls_disp-message.

          ls_disp-status  = icon_led_red.
        ENDIF.
      ENDIF.

    ENDIF.

*.
    MODIFY gt_disp FROM ls_disp INDEX ls_row-index.
    CLEAR: gt_bbkpf, gt_bbkpf[], gt_bbseg, gt_bbseg[], gt_msg, gt_msg[],
           ls_disp,  ls_bank.

  ENDLOOP.



ENDFORM.
*&---------------------------------------------------------------------*
*& Form make_message
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM make_message  USING    ps_msg TYPE fimsg
                   CHANGING ps_message.

  CALL FUNCTION 'FORMAT_MESSAGE'
    EXPORTING
      id        = ps_msg-msgid
      no        = ps_msg-msgno
      v1        = ps_msg-msgv1
      v2        = ps_msg-msgv2
      v3        = ps_msg-msgv3
      v4        = ps_msg-msgv4
    IMPORTING
      msg       = ps_message
    EXCEPTIONS
      not_found = 1
      OTHERS    = 2.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form make_reverse_document
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> LT_INDEX
*&---------------------------------------------------------------------*
FORM make_reverse_document USING  pt_rows TYPE lvc_t_row.

*.
  DATA: ls_disp TYPE ts_disp.
  DATA: lv_stblg TYPE stblg,
        lv_mcode TYPE msgty,
        lv_msg   TYPE bapi_msg.

*.
  LOOP AT pt_rows INTO DATA(ls_row).

    CLEAR ls_disp.
    ls_disp = gt_disp[ ls_row-index ].

    CALL FUNCTION 'ZFI_DOC_REVERSE'
      EXPORTING
        iv_bukrs = pa_bukrs
        iv_belnr = ls_disp-belnr
        iv_gjahr = ls_disp-tran_date(4)
      IMPORTING
        ev_stblg = lv_stblg
        ev_mcode = lv_mcode
        ev_msg   = lv_msg.


    IF lv_stblg IS NOT INITIAL.  "전표생성
      "역분개 성공인 경우
      ls_disp-belnr   = space.
      ls_disp-status  = icon_led_red.
      MESSAGE s072 WITH lv_msg INTO ls_disp-message.  "역분개전표 처리 성공(&)

      "zCfbt1020 테이블에서 해당하는 아래의 필드 값에 대해 update 처리
      UPDATE zCfbt1020 SET zfb_bstat = space
                          belnr     = space
                          gjahr     = space
                          message   = space
                          aedat     = sy-datum
                          aezet     = sy-uzeit
                          aenam     = sy-uname
                    WHERE bukrs       = pa_bukrs
                      AND if_trc_id   = ls_disp-if_trc_id
                      AND if_item_no  = ls_disp-if_item_no
                      AND bankcd      = ls_disp-bankcd
                      AND acct_no     = ls_disp-acct_no
                      AND currcd      = ls_disp-currcd.

      COMMIT WORK.

    ELSE.
      "역분개 실패인 경우
      ls_disp-status  = icon_led_red.
      ls_disp-message = lv_msg.

    ENDIF.

    MODIFY gt_disp FROM ls_disp INDEX ls_row-index.
    CLEAR: lv_stblg, lv_mcode, lv_msg.

  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_trangb
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM set_trangb .

*.
  CLEAR gr_chk.

*.
  IF pa_chk1 = abap_false AND pa_chk2 = abap_false.
    MESSAGE s010 DISPLAY LIKE zfb01_error.  "입금,출금 항목이 선택되지 않았습니다.
    gv_exit = abap_true.
    LEAVE LIST-PROCESSING.

  ELSE.
    IF pa_chk1 IS NOT INITIAL.
      APPEND VALUE #( sign = 'I' option = 'EQ' low = '1' ) TO gr_chk.
    ENDIF.

    IF pa_chk2 IS NOT INITIAL.
      APPEND VALUE #( sign = 'I' option = 'EQ' low = '2' ) TO gr_chk.
    ENDIF.
  ENDIF.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form conv_amount_sap
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM conv_amount_sap  USING   pv_curr
                              pv_amt.

*.
  CALL FUNCTION 'CURRENCY_AMOUNT_IDOC_TO_SAP'
    EXPORTING
      currency    = CONV waers( pv_curr )
      idoc_amount = pv_amt
    IMPORTING
      sap_amount  = pv_amt.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_sub_data
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM get_sub_data .

*. 펌뱅킹 은행계좌 정보
  SELECT * INTO CORRESPONDING FIELDS OF TABLE @gt_bank
    FROM zcfbt0010
   WHERE bukrs = @pa_bukrs
   ORDER BY banks, hbkid, hktid.

*. [EnDB] 복호화 추가


*. 전표유형
  SELECT * INTO CORRESPONDING FIELDS OF TABLE @gt_t003
    FROM t003
   WHERE xkoak = 'X'.  "공급업체 대상 전표유형

  DELETE ADJACENT DUPLICATES FROM gt_t003 COMPARING numkr.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_zfb_acct
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM set_zfb_acct  USING    ps_disp  TYPE  ts_disp.

*.
  DATA: lv_numkr TYPE numkr,
        ls_t003  LIKE LINE OF gt_t003.


*-- 펌뱅킹 계좌정보 지정 및 스크랩핑 전표 예외처리 대상 검증
  CLEAR gs_bank.

  READ TABLE gt_bank INTO gs_bank
        WITH KEY bankl     = ps_disp-bankcd
                 zfb_bankn = ps_disp-acct_no
                 waers     = ps_disp-currcd.
*
  IF sy-subrc = 0.
    ps_disp-zremark = gs_bank-zremark.

**  펌뱅킹 계좌유형 별, 입출금 거래내역 전표처리 예외항목 검증
    CASE ps_disp-tran_gb.
      WHEN '1'.
        "1) 입금: 가상계좌 정산내역
        CASE gs_bank-zfb_set_indt.
          WHEN 'I1'.  "가상계좌
            IF ps_disp-tran_des(3) = '가상정' .
              ps_disp-status  = icon_negative.
              ps_disp-gubun   = TEXT-t05.  "처리예외
              ps_disp-message = TEXT-m01.
              "입출금전표 제외대상 : 가상계좌 정산내역
            ENDIF.
        ENDCASE.

      WHEN '2'.
        "2) 출금: 펌뱅킹 출금내역
        "   이체매체로 검증 후, 출금 적요로 재검증
        CLEAR: lv_numkr, ls_t003.
        CASE gs_bank-zfb_set_outdt.
          WHEN 'O1'.           "원화출금
            "펌뱅킹 이체매체 검증
            IF ps_disp-tran_des = 'FB_RTF'.
              ps_disp-status    = icon_negative.
              ps_disp-stat_flg  = zfb01_u.
              ps_disp-dbtabname = gc_tab_bc.
              ps_disp-gubun     = TEXT-t05.  "처리예외
              ps_disp-message   = TEXT-m02.
              "입출금전표 제외대상 : 펌뱅킹 원화이체

            ELSE.
              "적요(1) : 펌뱅킹 원화출금 지급방법
              IF ps_disp-jukyo(1) = zfb01_b OR  "원화이체
                 ps_disp-jukyo(1) = zfb01_d OR  "가상계좌
                 ps_disp-jukyo(1) = zfb01_e.    "임직원지급

                "적요+1(2) : 지급전표번호 2자리
                lv_numkr = ps_disp-jukyo+1(2).

                READ TABLE gt_t003 INTO ls_t003
                      WITH KEY numkr = lv_numkr.
                IF sy-subrc = 0.
                  ps_disp-status    = icon_negative.
                  ps_disp-stat_flg  = zfb01_u.
                  ps_disp-dbtabname = gc_tab_bc.
                  ps_disp-gubun     = TEXT-t05.  "처리예외
                  ps_disp-message   = TEXT-m02.
                  "입출금전표 제외대상 : 펌뱅킹 원화이체
                ENDIF.
              ENDIF.
            ENDIF.

          WHEN 'O2'.           "해외송금
            "펌뱅킹 이체매체 검증
            IF ps_disp-tran_des = 'FB_RTF'.
              ps_disp-status    = icon_negative.
              ps_disp-stat_flg  = zfb01_u.
              ps_disp-dbtabname = gc_tab_fc.
              ps_disp-gubun     = TEXT-t05.  "처리예외
              ps_disp-message   = TEXT-m03.
              "입출금전표 제외대상 : 펌뱅킹 해외송금
            ELSE.
              "적요(1) : 펌뱅킹 해외송금 지급방법
              IF ps_disp-jukyo(1) = zfb01_t.  "해외송금

                "적요+1(2) : 지급전표번호 2자리
                lv_numkr = ps_disp-jukyo+1(2).

                READ TABLE gt_t003 INTO ls_t003
                      WITH KEY numkr = lv_numkr.
                IF sy-subrc = 0.
                  ps_disp-status    = icon_negative.
                  ps_disp-stat_flg  = zfb01_u.
                  ps_disp-dbtabname = gc_tab_fc.
                  ps_disp-gubun     = TEXT-t05.  "처리예외
                  ps_disp-message   = TEXT-m03.
                  "입출금전표 제외대상 : 펌뱅킹 해외송금
                ENDIF.
              ENDIF.
            ENDIF.

          WHEN 'O3'.           "해외송금 수수료 출금계좌(원화)
            "펌뱅킹 이체매체 검증
            IF ps_disp-tran_des = 'FB_RTF'.
              ps_disp-status    = icon_negative.
              ps_disp-stat_flg  = zfb01_u.
              ps_disp-dbtabname = gc_tab_bc.
              ps_disp-gubun     = TEXT-t05.  "처리예외
              ps_disp-message   = TEXT-m02.
              "입출금전표 제외대상 : 펌뱅킹 해외송금수수료
            ENDIF.
        ENDCASE.

      WHEN OTHERS.
    ENDCASE.

* 펌뱅킹 계좌관리가 안된 경우
  ELSE.
    ps_disp-status = icon_dummy.
    MESSAGE i009 INTO ps_disp-message.
    "펌뱅킹 은행계좌 정보 관리(T.code: ZFBC0010)가 필요합니다.

  ENDIF.


*-- 집금 처리 예외항목 검증
  IF ps_disp-jukyo(2) = '집금'.
    ps_disp-status    = icon_negative.
    ps_disp-stat_flg  = zfb01_u.
    ps_disp-dbtabname = gc_tab_bt.
    ps_disp-gubun     = TEXT-t05.  "처리예외
    ps_disp-message   = TEXT-m04.
    "입출금전표 제외대상 : 펌뱅킹 집금
  ENDIF.



*-- 상태 icon 지정
  IF ps_disp-status IS INITIAL.
    IF ps_disp-belnr IS INITIAL.
      ps_disp-status   = icon_led_red.
      ps_disp-stat_flg = zfb01_c.
    ELSE.
      IF ps_disp-augbl IS INITIAL.
        ps_disp-status = icon_led_yellow.
        ps_disp-gubun  = TEXT-t06.  "전표생성
      ELSE.
        ps_disp-status = icon_led_green.
        ps_disp-gubun  = TEXT-t07.  "반제완료
      ENDIF.
    ENDIF.
  ENDIF.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form post_auto
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM post_auto .

*.
  PERFORM lock_program.
  PERFORM posting_auto_document.
  PERFORM umlock_program.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form posting_auto_document
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM posting_auto_document .

*.
  DATA: lv_chk(1),
        lv_wrbtr(16).
  DATA: ls_post TYPE ts_disp.

*.
  DATA(lt_post) = gt_disp.
  DELETE lt_post WHERE stat_flg NE zfb01_c.


*-- 전표 처리
  LOOP AT lt_post INTO ls_post.

    " Go-Live 기준일자 점검
    IF sy-sysid = 'PRD' AND
       ls_post-tran_date < '20250101'.
      CONTINUE.
    ENDIF.

    " 계정코드 추출
    READ TABLE gt_bank INTO DATA(ls_bank)
          WITH KEY  bankl     = ls_post-bankcd
                    zfb_bankn = ls_post-acct_no
                    waers     = ls_post-currcd.

    IF sy-subrc NE 0.
      CONTINUE.
    ENDIF.

    " 전표 처리 구성
    CASE ls_post-tran_gb.
      WHEN '1'.  "입금

        WRITE ls_post-in_bal TO lv_wrbtr       LEFT-JUSTIFIED
                       CURRENCY ls_post-currcd NO-GAP.

        "BKPF
        APPEND VALUE #( tcode = 'FB01'
                        bukrs = pa_bukrs
                        blart = 'T3'    "입금전표
                        waers = ls_post-currcd
                        bktxt = '입금:' && ls_post-tran_date
                        budat = ls_post-tran_date
                        bldat = ls_post-tran_date )  TO gt_bbkpf.

        "LINE : 예금
        APPEND VALUE #( newbs = '40'
                        newko = ls_bank-hkont
                        wrbtr = lv_wrbtr
                        valut = ls_post-tran_date
                        sgtxt = ls_post-tran_date &&
                                ls_post-tran_time ) TO gt_bbseg.

        "LINE : 입금가계정
        APPEND VALUE #( newbs = '50'
                        newko = ls_bank-zhkont_in
                        wrbtr = lv_wrbtr
                        sgtxt = ls_post-tran_date &&
                                ls_post-tran_time ) TO gt_bbseg.

      WHEN '2'.  "출금

        WRITE ls_post-out_bal TO lv_wrbtr       LEFT-JUSTIFIED
                        CURRENCY ls_post-currcd NO-GAP.

        "BKPF
        APPEND VALUE #( tcode = 'FB01'
                        bukrs = pa_bukrs
                        blart = 'T2'    "출금전표
                        waers = ls_post-currcd
                        bktxt = '출금:' && ls_post-tran_date
                        budat = ls_post-tran_date
                        bldat = ls_post-tran_date )  TO gt_bbkpf.

        "LINE : 예금
        APPEND VALUE #( newbs = '50'
                        newko = ls_bank-hkont
                        wrbtr = lv_wrbtr
                        valut = ls_post-tran_date
                        sgtxt = ls_post-tran_date &&
                                ls_post-tran_time ) TO gt_bbseg.

        "LINE : 출금가계정
        APPEND VALUE #( newbs = '40'
                        newko = ls_bank-zhkont_out
                        wrbtr = lv_wrbtr
                        sgtxt = ls_post-tran_date &&
                                ls_post-tran_time ) TO gt_bbseg.
    ENDCASE.

    " ZFI_DOC_POSTING
*    CALL FUNCTION 'ZFI_DOC_POSTING'
*      EXPORTING
*        iv_post_type = 'C'
*        iv_bdc_mode  = p_bdcmd
*      TABLES
*        it_bbkpf     = gt_bbkpf
*        it_bbseg     = gt_bbseg
*        et_msg       = gt_msg.
*

    CALL FUNCTION 'ZCFI_POSTING_DOCUMENT'
      EXPORTING
        i_rfbifunct     = 'C'
        i_cmode         = p_bdcmd
*     IMPORTING
*       E_BUKRS         =
*       E_BELNR         =
*       E_GJAHR         =
*       E_MESSAGE       =
      TABLES
        t_bbkpf         = gt_bbkpf
        t_bbseg         = gt_bbseg
*       T_BWITH         =
        t_fimsg         = gt_msg
*       T_BBTAX         =
*       T_BSELK         =
*       T_BSELP         =
*       T_BSELP2        =
      EXCEPTIONS
        no_posting_data = 1
        error_mode      = 2
        posting_error   = 3
        OTHERS          = 4.




    READ TABLE gt_msg INTO DATA(ls_msg) WITH KEY msgid = 'F5' msgty = 'S' msgno = '312'.
    IF sy-subrc = 0.  "전표생성
      "전표가 성공인 경우,
      PERFORM make_message USING ls_msg CHANGING ls_post-message.

      ls_post-belnr  = ls_msg-msgv1.
      ls_post-status = icon_led_yellow.

      "zCfbt1020 테이블에서 해당하는 아래의 필드 값에 대해 update 처리
      UPDATE zCfbt1020 SET zfb_bstat = zfb01_c
                          belnr     = ls_post-belnr
                          gjahr     = ls_post-tran_date(4)
                          message   = ls_post-message
                          aedat     = sy-datum
                          aezet     = sy-uzeit
                          aenam     = sy-uname
                    WHERE bukrs          = pa_bukrs
                      AND if_trc_id      = ls_post-if_trc_id
                      AND if_item_no     = ls_post-if_item_no
                      AND bankcd         = ls_post-bankcd
                      AND acct_no        = ls_post-acct_no
                      AND currcd         = ls_post-currcd.

      COMMIT WORK.

    ELSE.
      "전표가 실패인 경우, 전표 처리 결과 메시지 구성
      READ TABLE gt_msg INTO ls_msg WITH KEY msgty = 'E'.
      IF sy-subrc = 0.
        PERFORM make_message USING ls_msg CHANGING ls_post-message.

        ls_post-status  = icon_led_red.

        "zCfbt1020 테이블에서 해당하는 아래의 필드 값에 대해 update 처리
        UPDATE zCfbt1020 SET message   = ls_post-message
                            aedat     = sy-datum
                            aezet     = sy-uzeit
                            aenam     = sy-uname
                      WHERE bukrs          = pa_bukrs
                        AND if_trc_id      = ls_post-if_trc_id
                        AND if_item_no     = ls_post-if_item_no
                        AND bankcd         = ls_post-bankcd
                        AND acct_no        = ls_post-acct_no
                        AND currcd         = ls_post-currcd.

        COMMIT WORK.

      ENDIF.
    ENDIF.


    " 전표 구성 Clear
    CLEAR: gt_bbkpf, gt_bbkpf[], gt_bbseg, gt_bbseg[], gt_msg, gt_msg[],
           ls_post,  ls_bank.

  ENDLOOP.


ENDFORM.
