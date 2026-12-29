// What Business Central 28.5 read for each test (local container, standalone run of this app; 27.5 read the same).
codeunit 50111 "BVR Expected"
{
    procedure Get(Cell: Text): Text
    begin
        case Cell of
            'TempParam_Default',
            'TempParam_Loaded':
                exit('before iso=Default f={Name: A..C, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=8 total now=0 n=0 | after iso=Default f={Name: A..C, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes');
            'TempParam_UpdLock',
            'TempParam_Loaded_UpdLock':
                exit('before iso=UpdLock f={Name: A..C, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=8 total now=0 n=0 | after iso=UpdLock f={Name: A..C, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes');
            'TempParam_UpdLock_NoFilter':
                exit('before iso=UpdLock f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=8 total now=0 n=0 | after iso=UpdLock f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes');
            'Variant_Ref_Default':
                exit('before iso=Default f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={Name: A..D, Status: Posted} grp=0 key=Id doc loaded=Yes amount loaded=Yes n=3 | after iso=Default f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes');
            'Variant_Ref_UpdLock':
                exit('before iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Id doc loaded=Yes amount loaded=Yes n=3 | after iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes');
            'Variant_Ref_Loaded':
                exit('before iso=Default f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No | copy iso=Default f={Name: A..D, Status: Posted} grp=0 key=Status,Name doc loaded=Yes amount loaded=No n=3 | after iso=Default f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No');
            'Variant_Ref_Loaded_UpdLock':
                exit('before iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No | copy iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Status,Name doc loaded=Yes amount loaded=No n=3 | after iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No');
            'Variant_Assign_UpdLock':
                exit('before iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes | assigned iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes n=5 | after iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes');
            'Variant_PassedOn_UpdLock',
            'Interface_UpdLock',
            'PageCallee_UpdLock',
            'ReportCallee_UpdLock',
            'TableExtCallee_UpdLock',
            'TableRecCaller_UpdLock',
            'TableExtCaller_UpdLock',
            'PageCaller_UpdLock',
            'PageRecCaller_UpdLock',
            'ReportCaller_UpdLock',
            'OwnTableLocal_ToOwn_UpdLock',
            'OwnTableLocal_ToCodeunit_UpdLock',
            'OwnTableRec_ToOwn_UpdLock',
            'UpdLockAfterRead':
                exit('before iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 total now=102 n=5 first=1 amount=10 total found=0 | after iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes');
            'Variant_Direct_UpdLock':
                exit('before iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes | ref iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Id doc loaded=Yes amount loaded=Yes n=3 | after iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes');
            'Interface_Default':
                exit('before iso=Default f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 total now=102 n=5 first=1 amount=10 total found=0 | after iso=Default f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes');
            'Interface_Loaded',
            'PageCallee_Loaded',
            'ReportCallee_Loaded',
            'TableCallee_Loaded',
            'TableExtCallee_Loaded':
                exit('before iso=Default f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2 total now=0 n=5 first=4 amount=40 total found=0 | after iso=Default f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No');
            'Interface_Loaded_UpdLock',
            'TableExtCaller_Loaded_UpdLock',
            'OwnTableLocal_ToOwn_Loaded_UpdLock',
            'OwnTableLocal_ToCodeunit_Loaded_UpdLock':
                exit('before iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2 total now=0 n=5 first=4 amount=40 total found=0 | after iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No');
            'DataItem_Own_Plain_Key',
            'DataItem_Nested_Own_Plain_Key':
                exit('before iso=Default f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes id=3 total now=0 n=5 first=4 amount=40 total found=0 | after iso=Default f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes ## before iso=Default f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes id=2 total now=0 n=5 first=4 amount=40 total found=0 | after iso=Default f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes ##');
            'DataItem_Own_Plain_UpdLock_Key':
                exit('before iso=UpdLock f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes id=3 total now=0 n=5 first=4 amount=40 total found=0 | after iso=UpdLock f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes ## before iso=UpdLock f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes id=2 total now=0 n=5 first=4 amount=40 total found=0 | after iso=UpdLock f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes ##');
            'DataItem_Own_Loaded_Key',
            'DataItem_OtherInstance_Loaded_Key',
            'DataItem_Nested_Loaded_Key',
            'DataItem_Nested_Own_Loaded_Key':
                exit('before iso=Default f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=3 total now=0 n=5 first=4 amount=40 total found=0 | after iso=Default f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No ## before iso=Default f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2 total now=0 n=5 first=4 amount=40 total found=0 | after iso=Default f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No ##');
            'DataItem_Own_Loaded_UpdLock_Key',
            'DataItem_OtherInstance_Loaded_UpdLock_Key',
            'DataItem_Nested_Own_Loaded_UpdLock_Key':
                exit('before iso=UpdLock f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=3 total now=0 n=5 first=4 amount=40 total found=0 | after iso=UpdLock f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No ## before iso=UpdLock f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2 total now=0 n=5 first=4 amount=40 total found=0 | after iso=UpdLock f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No ##');
            'DataItem_Plain':
                exit('before iso=Default f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=3 total now=103 n=5 first=1 amount=10 total found=0 | after iso=Default f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes ## before iso=Default f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 total now=102 n=5 first=1 amount=10 total found=0 | after iso=Default f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes ##');
            'DataItem_UpdLock':
                exit('before iso=UpdLock f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=3 total now=103 n=5 first=1 amount=10 total found=0 | after iso=UpdLock f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes ## before iso=UpdLock f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 total now=102 n=5 first=1 amount=10 total found=0 | after iso=UpdLock f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes ##');
            'DataItem_Loaded_Key':
                exit('before iso=Default f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=3 total now=0 n=5 first=4 amount=40 total found=0 | after iso=Default f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No ## before iso=Default f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2 total now=0 n=5 first=4 amount=40 total found=0 | after iso=Default f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No ##');
            'DataItem_Loaded_UpdLock_Key':
                exit('before iso=UpdLock f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=3 total now=0 n=5 first=4 amount=40 total found=0 | after iso=UpdLock f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No ## before iso=UpdLock f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2 total now=0 n=5 first=4 amount=40 total found=0 | after iso=UpdLock f={Name: C..D} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No ##');
            'AutoCalc_Default':
                exit('before iso=Default f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes id=2 total now=102 n=5 first=4 amount=40 total found=0 | after iso=Default f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes total=102');
            'AutoCalc_UpdLock':
                exit('before iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes id=2 total now=102 n=5 first=4 amount=40 total found=0 | after iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes total=102');
            'AutoCalc_Loaded':
                exit('before iso=Default f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2 total now=102 n=5 first=4 amount=40 total found=0 | after iso=Default f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No total=102');
            'AutoCalc_Loaded_UpdLock':
                exit('before iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2 total now=102 n=5 first=4 amount=40 total found=0 | after iso=UpdLock f={Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No total=102');
            'OneFilters_Interface_UpdLock',
            'OneFilters_Page_UpdLock',
            'OneFilters_Report_UpdLock',
            'OneFilters_TableExt_UpdLock':
                exit('before iso=UpdLock f={Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 total now=102 n=5 first=1 amount=10 total found=0 | after iso=UpdLock f={Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes');
            'OneFilters_Interface_Loaded',
            'OneFilters_Page_Loaded',
            'OneFilters_Report_Loaded',
            'OneFilters_TableExt_Loaded':
                exit('before iso=Default f={Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2 total now=0 n=5 first=4 amount=40 total found=0 | after iso=Default f={Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No');
            'ThreeFilters_Interface_UpdLock',
            'ThreeFilters_Page_UpdLock',
            'ThreeFilters_Report_UpdLock',
            'ThreeFilters_TableExt_UpdLock':
                exit('before iso=UpdLock f={Id: 1..5, Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 total now=102 n=5 first=1 amount=10 total found=0 | after iso=UpdLock f={Id: 1..5, Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes');
            'ThreeFilters_Interface_Loaded',
            'ThreeFilters_Page_Loaded',
            'ThreeFilters_Report_Loaded',
            'ThreeFilters_TableExt_Loaded':
                exit('before iso=Default f={Id: 1..5, Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No id=2 total now=0 n=5 first=4 amount=40 total found=0 | after iso=Default f={Id: 1..5, Name: A..D, Status: Posted} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=No');
            'FiveFilters_Interface_UpdLock',
            'FiveFilters_Page_UpdLock',
            'FiveFilters_Report_UpdLock',
            'FiveFilters_TableExt_UpdLock':
                exit('before iso=UpdLock f={Id: 1..5, Name: A..D, Status: Posted, Amount: 0..100, Doc: D1..D5} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 total now=102 n=5 first=1 amount=10 total found=0 | after iso=UpdLock f={Id: 1..5, Name: A..D, Status: Posted, Amount: 0..100, Doc: D1..D5} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes');
            'FiveFilters_Interface_Loaded',
            'FiveFilters_Page_Loaded',
            'FiveFilters_Report_Loaded',
            'FiveFilters_TableExt_Loaded':
                exit('before iso=Default f={Id: 1..5, Name: A..D, Status: Posted, Amount: 0..100, Doc: D1..D5} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes id=2 total now=0 n=5 first=4 amount=40 total found=0 | after iso=Default f={Id: 1..5, Name: A..D, Status: Posted, Amount: 0..100, Doc: D1..D5} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes');
            'Closed_FromTrigger',
            'Closed_Attribute':
                exit('before iso=Default f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes | copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 total now=102 n=5 first=1 amount=10 total found=0 | after iso=Default f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes');
            'Closed_XRec':
                exit('before iso=Default f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes | xrec iso=Default f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=No amount loaded=No | copy iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=0 total now=0 n=5 first=1 amount=10 total found=0 | after iso=Default f={Name: A..D, Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes');
        end;
        exit('no reading of Business Central for ' + Cell);
    end;
}
