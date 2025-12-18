FUNCTION ZCFB_SEND_ACCTHOLDER_REQUEST.
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     VALUE(IV_IFID) TYPE  ZCECA_IF_ID DEFAULT 'IF_FB_001'
*"     VALUE(IS_BODY) TYPE  ZCL_CA_IF_LOG=>TS_VANACCT
*"  EXPORTING
*"     VALUE(ES_RETURN) TYPE  ZCCAS_IF_RETURN
*"     VALUE(ES_API_RESULT) TYPE  ZCL_CA_IF_LOG=>TS_ACCT_RETURN
*"----------------------------------------------------------------------
************************************************************************
* System       : SAP
* Modules      : FB
* Func. Group  : ZFB_FG001
* Function ID  : ZFB_SEND_ACCTHOLDER_REQUEST
* Func. Desc.  : [FB] 예금주명 조회 요청 (FirmBanking <- SAP)
* Create Date  : 2025.04.14
* Create User  : CON_ABAP02(윤여진)
************************************************************************
*                       Change History
* ---------  ----------  --------------  ------------------------------
* Chg. No    Chg. Date   Chg. User          Change Desc.
* ---------  ----------  --------------  ------------------------------
*     01     2025.08.07  CON_ABAP01       API(outbound)방식으로 전환 처리
************************************************************************

*       Global data declarations
  zcl_ca_if_log=>set_if_log(
    EXPORTING
      iv_if_id     = iv_ifid
      it_parameter = VALUE #( ( parameter = 'IV_IFID'       paramtype = 'I' value = REF #( iv_ifid ) )
                              ( parameter = 'IS_BODY'       paramtype = 'I' value = REF #( is_body ) )
                              ( parameter = 'ES_RETURN'     paramtype = 'E' value = REF #( es_return  ) )
                              ( parameter = 'ES_API_RESULT' paramtype = 'E' value = REF #( es_api_result ) ) )
    RECEIVING
      rv_end       = DATA(lv_end) ).

  CHECK lv_end IS INITIAL.

  es_api_result = zcl_ca_if_log=>send_acctholder_request( is_body = is_body ).

  IF es_api_result IS INITIAL OR es_return-e_message IS NOT INITIAL.
    es_return-e_status = zca01_error.
    es_return-e_message = es_api_result-err_msg.
  ELSE.
    es_return-e_status = zca01_success.
  ENDIF.

*

ENDFUNCTION.
