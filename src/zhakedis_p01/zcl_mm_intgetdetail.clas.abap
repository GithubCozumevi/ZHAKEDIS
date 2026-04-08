CLASS zcl_mm_intgetdetail DEFINITION
 PUBLIC FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    INTERFACES if_rap_query_provider .
  PROTECTED SECTION.
  PRIVATE SECTION.
    METHODS handle_paging
      IMPORTING
        i_io_request TYPE REF TO if_rap_query_request.
ENDCLASS.



CLASS zcl_mm_intgetdetail IMPLEMENTATION.


  METHOD handle_paging.
    DATA(offset) = i_io_request->get_paging(  )->get_offset( ).
    DATA(page_size) = i_io_request->get_paging(  )->get_page_size(  ).
    DATA(max_rows) = COND #( WHEN page_size = if_rap_query_paging=>page_size_unlimited THEN 0 ELSE page_size ).
  ENDMETHOD.


  METHOD if_rap_query_provider~select.

    DATA: ls_request           TYPE  zmms_int_imp,
          ls_impdata           TYPE zmms_int_detail_imp,

          lt_return            TYPE TABLE OF zmmr_int_getdetail,
          ls_response          TYPE zmms_int_detail_resp,
          lt_response          TYPE TABLE OF zmms_int_detail_resp,
          lt_item              TYPE  zmmtt_int_save,
          lv_serviceentrysheet TYPE  mmpur_ses_serviceentrysheet,
          lv_purchaseorder     TYPE  ebeln,
          lv_status            TYPE zmmd_intstatu,
          lv_statust           TYPE char20,

          lv_active            TYPE xfeld.

    DATA(lv_date) = sy-datum.
    DATA: lv_sdate TYPE dats.
    handle_paging( io_request ).
    DATA(filters) = io_request->get_filter(  ).
    IF io_request->is_data_requested(  ).
      TRY.
          DATA(ranges) = filters->get_as_ranges(  ).
        CATCH cx_rap_query_filter_no_range.
      ENDTRY.

      IF line_exists( ranges[ name = 'FILTER' ] ).
        DATA(lr_filter) = VALUE #( ranges[ name = 'FILTER' ]-range ).
        READ TABLE lr_filter INTO DATA(ls_filter) INDEX 1.
        IF ls_filter-low IS NOT INITIAL.
          /ui2/cl_json=>deserialize( EXPORTING json = ls_filter-low pretty_name = /ui2/cl_json=>pretty_mode-camel_case CHANGING data = ls_impdata ).
        ENDIF.
      ENDIF.
    ENDIF.

    CLEAR: lv_serviceentrysheet,lv_purchaseorder,lt_item,  lv_active.
    lv_serviceentrysheet =  ls_impdata-serviceentrysheet.
    lv_purchaseorder =  ls_impdata-purchaseorder.
    SELECT  purchaseorder   ,
            serviceentrysheet,
            item           AS lineno ,
            plant                 ,
            interruptioncurrency  ,
            netpriceamount       ,
            statu                ,
            interruptiontype      ,
            interruptiontypetext  ,
            amount              ,
            taxcode,
            conditionrateratio    ,
            amountwithtax        ,
            note
      FROM zmmt_inter_log
     WHERE serviceentrysheet = @lv_serviceentrysheet
       AND purchaseorder = @lv_purchaseorder
      ınto cORRESPONDING FIELDS of tABLE @lt_item.
    IF sy-subrc IS INITIAL.
      lv_status =  VALUE #( lt_item[ 1 ]-statu OPTIONAL ).

      IF lv_status EQ '1'.
        lv_statust = 'İşleniyor'.
        lv_active = 'X'.
      ELSEIF  lv_status EQ '2'.
        lv_statust = 'Kapatıldı'.
        lv_active =  ''.
      ENDIF.

    ELSE.
      lv_status = '1'.
      lv_statust = 'İşleniyor'.
      lv_active = 'X'.
    ENDIF.

*    IF lt_item IS INITIAL.
*
*      SELECT SINGLE
*             yy1_arabuluculuktmk,
*             yy1_avanskesintioran,
*             yy1_kesinteminatk,
*             yy1_nakitteminatk,
*             yy1_stopajkesintioran,
*             documentcurrency
*        FROM i_purchaseorderapi01
*       WHERE purchaseorder = @lv_purchaseorder
*        INTO @DATA(ls_po).
*
*      SELECT SUM( netpriceamount )
*        FROM i_serviceentrysheetitemapi01
*       WHERE serviceentrysheet = @lv_serviceentrysheet
*        INTO @DATA(lv_hakedis).
*
*      SELECT *
*        FROM zmmt_inter_type
*        INTO TABLE @DATA(lt_itype_auto).
*
*      TYPES: BEGIN OF ty_map,
*               fieldval TYPE p LENGTH 8 DECIMALS 2,
*               inttype  TYPE zmmd_interruptiontype,
*             END OF ty_map.
*
*      DATA lt_map TYPE TABLE OF ty_map.
*      lt_map = VALUE #(
*          ( fieldval = ls_po-yy1_arabuluculuktmk   inttype = '004' )
*          ( fieldval = ls_po-yy1_avanskesintioran   inttype = '006' )
*          ( fieldval = ls_po-yy1_kesinteminatk      inttype = '002' )
*          ( fieldval = ls_po-yy1_nakitteminatk      inttype = '003' )
*          ( fieldval = ls_po-yy1_stopajkesintioran  inttype = '005' )
*      ).
*
*      DATA ls_auto_item TYPE zmms_int_save.
*      DATA(lv_lineno) = 0.
*
*      LOOP AT lt_map INTO DATA(ls_map).
*        IF ls_map-fieldval <> 0.
*          lv_lineno = lv_lineno + 1.
*
*          READ TABLE lt_itype_auto INTO DATA(ls_it_auto)
*              WITH KEY interruptiontype = ls_map-inttype.
*
*          CLEAR ls_auto_item.
*          ls_auto_item-purchaseorder        = lv_purchaseorder.
*          ls_auto_item-serviceentrysheet    = lv_serviceentrysheet.
*          ls_auto_item-lineno               = lv_lineno.
*          ls_auto_item-interruptiontype     = ls_map-inttype.
*          ls_auto_item-interruptiontypetext = ls_it_auto-interruptiontypetxt.
*          ls_auto_item-amount               = lv_hakedis * ls_map-fieldval / 100.
*          ls_auto_item-taxcode              = ls_it_auto-taxcode.
*          ls_auto_item-interruptioncurrency = ls_po-documentcurrency.
*          ls_auto_item-statu                = '1'.
*
*          APPEND ls_auto_item TO lt_item.
*        ENDIF.
*      ENDLOOP.
*
*    ENDIF.



    ls_response-tdata = lt_item.
    APPEND ls_response TO lt_response.
    /ui2/cl_json=>serialize( EXPORTING data = lt_response pretty_name = /ui2/cl_json=>pretty_mode-camel_case RECEIVING r_json = DATA(lv_res_json) ).
    APPEND INITIAL LINE TO lt_return ASSIGNING FIELD-SYMBOL(<fs_return>).
    <fs_return>-evjson = lv_res_json.

    <fs_return>-status = lv_status.
    <fs_return>-statust = lv_statust.
    <fs_return>-filter    = space.
    <fs_return>-active =   lv_active.

    io_response->set_data( lt_return ).
    IF io_request->is_total_numb_of_rec_requested(  ).
      io_response->set_total_number_of_records( lines( lt_return ) ).
    ENDIF.


  ENDMETHOD.
ENDCLASS.
