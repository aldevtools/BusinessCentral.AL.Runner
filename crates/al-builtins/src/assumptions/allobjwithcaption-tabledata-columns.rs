AllobjwithcaptionTabledataColumns => {
    id: "allobjwithcaption-tabledata-columns",
    assumed: "The TableData row of a table in AllObjWithCaption has the Table row's App Package ID, App Runtime Package ID, App ID and AL Namespace, as AllObj's TableData row has them (corpus:\"LT P163 AllObj Namespace\"/UgRow, corpus:\"LT P163 AllObj Namespace\"/UG_AllObj_TableDataRow_OfContact_AllColumns). Its existence, name, caption and subtype are pinned (corpus:\"LT P163 AllObj Namespace\"/PwTableData, corpus:\"LT P163 AllObj Namespace\"/PW_AllObj_RowsOfTheNamespace, corpus:\"LT P163 AllObj Namespace\"/PW_AllObj_TableDataRowPerTableKind).",
    tests: "No Microsoft test: an outside report, an ISV app's install code that validates a setup field reading AllObjWithCaption for TableData 5050; metadata/CmInstallObjects.al counts the own objects of AllObjWithCaption by App Package ID.",
    probe: "Corpus writer Y64: corpus:\"LT Y64 Install Leads\" (the AllObj and AllObjWithCaption TableData rows, read during the per-company and per-database install), pinned by corpus pin 4b6013d0, but this runtime refuses its four tests: the install code calls NavApp.LoadPackageData. Retire once they run.",
}
