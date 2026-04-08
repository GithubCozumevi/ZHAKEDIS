CLASS zcl_mm_setinttable DEFINITION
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



CLASS ZCL_MM_SETINTTABLE IMPLEMENTATION.


  METHOD handle_paging.
    DATA(offset) = i_io_request->get_paging(  )->get_offset( ).
    DATA(page_size) = i_io_request->get_paging(  )->get_page_size(  ).
    DATA(max_rows) = COND #( WHEN page_size = if_rap_query_paging=>page_size_unlimited THEN 0 ELSE page_size ).
  ENDMETHOD.


  METHOD if_rap_query_provider~select.

    DATA: ls_request           TYPE  zmms_int_imp_create,
          lt_impitems          TYPE zmmtt_int_save,
          lv_serviceentrysheet TYPE mmpur_ses_serviceentrysheet,
          lt_return            TYPE TABLE OF zmmr_int_settable,
          ls_response          TYPE  zmms_int_create_exp,
          lt_message           TYPE zmmtt_intmessage,
          lv_status            TYPE zmmd_intstatu,
          lv_statust           TYPE char20,
          lv_amount            TYPE zmmd_mmpur_ses_item_netprice,
          lt_response          TYPE TABLE OF zmms_int_create_exp.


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
          /ui2/cl_json=>deserialize( EXPORTING json = ls_filter-low pretty_name = /ui2/cl_json=>pretty_mode-camel_case CHANGING data = ls_request ).
        ENDIF.
      ENDIF.
    ENDIF.

    DATA(lo_json) = NEW /ui2/cl_json( ).
    lo_json->deserialize(
      EXPORTING
        json = ls_request-ivjson
      CHANGING
        data = lt_impitems ).
         lv_serviceentrysheet   = ls_request-iv_serviceentrysheet.
*    IF lt_impitems[] IS INITIAL.
*      APPEND VALUE #( type = 'E' message =  'Veriler gelmedi.'  ) TO lt_message.
*    ELSE.
      .
      DATA: ls_item    TYPE zmmt_inter_log,
            lt_item    TYPE TABLE OF zmmt_inter_log,
            lv_line_no TYPE numc4,
            lv_flag    TYPE char1,
            lv_mess    TYPE char255,
            lv_mess1   TYPE char255,
            lv_mess2   TYPE char255.

      SELECT *
      FROM zmmt_inter_type
      FOR ALL ENTRIES IN @lt_impitems
      WHERE interruptiontype EQ @lt_impitems-interruptiontype
      INTO TABLE @DATA(lt_itype).


      SELECT i_taxcodetext~taxcode,
                  taxcodename,
                  i_taxcoderate~conditionrateratio
             FROM i_taxcodetext
             INNER JOIN i_taxcoderate ON i_taxcoderate~taxcode  = i_taxcodetext~taxcode
                                     AND i_taxcoderate~taxcalculationprocedure = i_taxcodetext~taxcalculationprocedure
      FOR ALL ENTRIES IN @lt_impitems
      WHERE i_taxcodetext~taxcode EQ @lt_impitems-taxcode
           INTO TABLE @DATA(lt_tax).



      LOOP AT lt_impitems INTO DATA(ls_d).
        MOVE-CORRESPONDING ls_d TO  ls_item .
*        lv_serviceentrysheet   = ls_d-serviceentrysheet.
        ls_item-item = ls_d-lineno.
        ls_item-statu = '1'.
        IF ls_item-amount IS INITIAL.
       lv_flag = 'X'.
          APPEND VALUE #( type = 'E' message =  'Miktar boş olamaz'  ) TO lt_message.
        ENDIF.
        READ TABLE lt_itype INTO DATA(ls_it) WITH KEY interruptiontype = ls_item-interruptiontype.
        IF sy-subrc IS NOT INITIAL.
         lv_flag = 'X'.
          APPEND VALUE #( type = 'E' message =  'Lütfen kayıtlı kesinti türlerini kullanınız'  ) TO lt_message.
        ENDIF.

           READ TABLE lt_tax INTO DATA(ls_tax) WITH KEY taxcode = ls_item-taxcode.
        IF sy-subrc IS NOT INITIAL.
          lv_flag = 'X'.
          APPEND VALUE #( type = 'E' message =  'Lütfen kayıtlı vergi türlerini kullanınız'  ) TO lt_message.
        ENDIF.
        ls_item-local_last_changed_at = sy-datum.
        ls_item-local_last_changed_by = sy-uzeit.
        APPEND ls_item TO lt_item.
        CLEAR: ls_item .

      ENDLOOP.




      IF  lv_flag IS INITIAL.

        zcl_mm_int_gen=>get_instance(
                 IMPORTING
                   r_instance = DATA(ro_instance)
               ).

        lv_status =  '1'.
        lv_statust =  'İşleniyor'.


        ro_instance->create_int(
          it_item              =  lt_item
          iv_serviceentrysheet = lv_serviceentrysheet
        ).
*          it_item = lt_item
*        ).
        APPEND VALUE #( type = 'S' message =  'Veriler kayıt edildi.'  ) TO lt_message.
        lv_amount =  REDUCE zmmd_mmpur_ses_item_netprice( INIT val TYPE zmmd_mmpur_ses_item_netprice
                          FOR wa IN lt_item
*                  WHERE ( serviceentrysheet EQ <fs_response>-serviceentrysheet )
                       NEXT val = val + wa-amount ).


      ELSE.



      ENDIF.


*    ENDIF.
    IF lv_status EQ '1'.
      lv_statust = 'İşleniyor'.
    ELSEIF  lv_status EQ '2'.
      lv_statust = 'Kapatıldı'.

    ENDIF.


    /ui2/cl_json=>serialize( EXPORTING data = lt_message pretty_name = /ui2/cl_json=>pretty_mode-camel_case RECEIVING r_json = DATA(lv_res_json) ).
    APPEND INITIAL LINE TO lt_return ASSIGNING FIELD-SYMBOL(<fs_return>).
    <fs_return>-evjson = lv_res_json.
    <fs_return>-status = lv_status.
    <fs_return>-statust = lv_statust.
    <fs_return>-amount =  lv_amount.
    <fs_return>-filter    = space.
    "RETURN
    io_response->set_data( lt_return ).
    IF io_request->is_total_numb_of_rec_requested(  ).
      io_response->set_total_number_of_records( lines( lt_return ) ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
