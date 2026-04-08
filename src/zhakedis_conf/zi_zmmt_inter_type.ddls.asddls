@EndUserText.label: 'Kesinti Türü Bakım Tablosu'
@AccessControl.authorizationCheck: #MANDATORY
@Metadata.allowExtensions: true
define view entity ZI_zmmt_inter_type
  as select from zmmt_inter_type
  association to parent ZI_zmmt_inter_type_S as _zmmt_inter_typeS on $projection.SingletonID = _zmmt_inter_typeS.SingletonID
{
  key interruptiontype as Interruptiontype,
  interruptiontypetxt as Interruptiontypetxt,
  taxcode             as Taxcode,
  @Consumption.hidden: true
  1 as SingletonID,
  _zmmt_inter_typeS
}
