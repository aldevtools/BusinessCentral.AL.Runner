// What Business Central 28.5 read for each test (local container, standalone run of this app).
codeunit 50111 "BVP Expected"
{
    procedure Get(Cell: Text): Text
    begin
        case Cell of
            'Loaded_Codeunit_Key',
            'Loaded_TableRec_Key',
            'Loaded_TableLocal_Key',
            'Loaded_Page_Key',
            'Loaded_Report_Key',
            'Loaded_TableExt_Key',
            'Loaded_CodeunitGlobal_Key',
            'Loaded_OtherTable_Key',
            'Loaded_PageRec_Key':
                exit('before iso=Default f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2 | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2 n=5 first=4 amount=40 | after iso=Default f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2');
            'Loaded_Codeunit_Range',
            'Loaded_TableRec_Range',
            'Loaded_TableLocal_Range',
            'Loaded_Page_Range',
            'Loaded_Report_Range',
            'Loaded_TableExt_Range':
                exit('before iso=Default f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2 | copy iso=Default f={Status: Open} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=No id=2 n=2 first=1 amount=10 | after iso=Default f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2');
            'Loaded_Codeunit_CalcFields',
            'Loaded_TableRec_CalcFields',
            'Loaded_TableLocal_CalcFields',
            'Loaded_Page_CalcFields',
            'Loaded_Report_CalcFields',
            'Loaded_TableExt_CalcFields':
                exit('before iso=Default f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2 | total=102 copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=No id=2 n=5 first=1 amount=10 | after iso=Default f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2');
            'Loaded_Codeunit_Count',
            'Loaded_TableRec_Count',
            'Loaded_TableLocal_Count',
            'Loaded_Page_Count',
            'Loaded_Report_Count',
            'Loaded_TableExt_Count':
                exit('before iso=Default f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2 | count=5 copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=No id=2 n=5 first=1 amount=10 | after iso=Default f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2');
            'Loaded_Codeunit_Filters',
            'Loaded_TableRec_Filters',
            'Loaded_TableLocal_Filters',
            'Loaded_Page_Filters',
            'Loaded_Report_Filters',
            'Loaded_TableExt_Filters':
                exit('before iso=Default f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2 | filters={} copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=No id=2 n=5 first=1 amount=10 | after iso=Default f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2');
            'Loaded_Codeunit_Event',
            'Loaded_TableRec_Event',
            'Loaded_TableLocal_Event',
            'Loaded_Page_Event',
            'Loaded_Report_Event',
            'Loaded_TableExt_Event':
                exit('before iso=Default f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2 | event id=2 copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2 n=5 first=4 amount=40 | after iso=Default f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2');
            'Iso_Default_TwoFilters',
            'Iso_LockTable_TwoFilters':
                exit('before iso=Default f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 | total=102 copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 n=5 first=1 amount=10 | after iso=Default f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2');
            'Iso_ReadCommitted_TwoFilters':
                exit('before iso=ReadCommitted f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 | total=102 copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 n=5 first=1 amount=10 | after iso=ReadCommitted f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2');
            'Iso_UpdLock_TwoFilters',
            'Iso_UpdLock_TableProcedure',
            'Iso_UpdLock_CopyOfCopy',
            'Iso_UpdLock_TableCallee',
            'Iso_UpdLock_EventSubscriber':
                exit('before iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 | total=102 copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 n=5 first=1 amount=10 | after iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2');
            'Iso_RepeatableRead_TwoFilters':
                exit('before iso=RepeatableRead f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 | total=102 copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 n=5 first=1 amount=10 | after iso=RepeatableRead f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2');
            'Iso_ReadUncommitted_TwoFilters':
                exit('before iso=ReadUncommitted f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 | total=102 copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 n=5 first=1 amount=10 | after iso=ReadUncommitted f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2');
            'Iso_UpdLock_NoFilter':
                exit('before iso=UpdLock f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 | total=101 copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 n=5 first=1 amount=10 | after iso=UpdLock f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1');
            'Iso_ReadUncommitted_NoFilter':
                exit('before iso=ReadUncommitted f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 | total=101 copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 n=5 first=1 amount=10 | after iso=ReadUncommitted f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1');
            'Iso_UpdLock_OneFilter':
                exit('before iso=UpdLock f={Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 | total=102 copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 n=5 first=1 amount=10 | after iso=UpdLock f={Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2');
            'Iso_LockTable_NoFilter':
                exit('before iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 | total=101 copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 n=5 first=1 amount=10 | after iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1');
            'Iso_UpdLock_ByVar':
                exit('before iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 | total=102 copy iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 n=3 first=2 amount=20 | after iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2');
            'Iso_UpdLock_Temporary':
                exit('before iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=7 | total=0 copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=7 n=5 first=1 amount=10 | after iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=7');
            'IsoLoaded_Codeunit_Key',
            'IsoLoaded_TableRec_Key',
            'IsoLoaded_Page_Key',
            'IsoLoaded_Report_Key':
                exit('before iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2 | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2 n=5 first=4 amount=40 | after iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2');
        end;
        exit('no reading of Business Central for ' + Cell);
    end;
}
