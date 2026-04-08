CLASS zcl_mm_shtaxcode DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    INTERFACES if_rap_query_provider .
  PROTECTED SECTION.
  PRIVATE SECTION.
    METHODS handle_paging
      IMPORTING
        i_io_request TYPE REF TO if_rap_query_request.
ENDCLASS.



CLASS ZCL_MM_SHTAXCODE IMPLEMENTATION.


 METHOD handle_paging.
    DATA(offset) = i_io_request->get_paging(  )->get_offset( ).
    DATA(page_size) = i_io_request->get_paging(  )->get_page_size(  ).
    DATA(max_rows) = COND #( WHEN page_size = if_rap_query_paging=>page_size_unlimited THEN 0 ELSE page_size ).
  ENDMETHOD.


  METHOD if_rap_query_provider~select.


 DATA lt_list TYPE STANDARD TABLE OF zmmr_shTAXCODE .

   FIELD-SYMBOLS: <fs_mr_values> TYPE STANDARD TABLE,
                   <fs_mr_value>  TYPE any.

    DATA(lv_entity) = io_request->get_entity_id(  ).
    DATA(filters) = io_request->get_filter(  ).
    DATA(params) = io_request->get_parameters(  ).

    IF io_request->is_data_requested(  ).
      DATA(asd) = io_request->get_requested_elements(  ).
    ENDIF.

    IF io_request->is_data_requested(  ).
      handle_paging( io_request ).

      TRY.
          DATA(ranges) = filters->get_as_ranges(  ).
        CATCH cx_rap_query_filter_no_range.
          "handle exception
      ENDTRY.

      IF line_exists( ranges[ name = 'TAXCODE' ] ).
        DATA(lrt_TAXCODE) = VALUE #( ranges[ name = 'TAXCODE' ]-range ).
             DELETE lrt_TAXCODE WHERE LOW = 'SOA'.
      ENDIF.



      DATA(lv_offset) = io_request->get_paging(  )->get_offset( ).
      DATA(lv_rowcount) = io_request->get_paging(  )->get_page_size(  ).


      SELECT I_TaxCodeText~TAXCODE,
             TAXCODENAME,
             I_TAXCODERATE~ConditionRateRatio
        FROM I_TAXCODETEXT
        INNER JOIN I_TAXCODERATE ON I_TAXCODERATE~TaxCode  = I_TAXCODETEXT~TaxCode
                                AND I_TAXCODERATE~TaxCalculationProcedure = I_TAXCODETEXT~TaxCalculationProcedure
        WHERE (
*         I_TaxCodeText~TAXCODE  IN @lrt_TAXCODE AND
               Language  eq 'T' )
              ORDER BY I_TaxCodeText~TAXCODE
        INTO CORRESPONDING FIELDS OF TABLE @lt_list
        OFFSET @lv_offset
        UP TO @lv_rowcount ROWS.


    ENDIF.
    io_response->set_data( lt_list ).
    IF io_request->is_total_numb_of_rec_requested(  ).
      io_response->set_total_number_of_records( lines( lt_list ) ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
