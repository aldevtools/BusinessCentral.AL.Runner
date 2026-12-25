table 78750 "RR Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Others; Integer) { FieldClass = FlowField; CalcFormula = count("RR Other"); }
        field(3; Total; Integer) { FieldClass = FlowField; CalcFormula = sum("RR Other".Id); }
    }
    keys { key(PK; Id) { Clustered = true; } }
    trigger OnDelete()
    var Ctl: Codeunit "RR Ctl";
    begin
        if Ctl.Place() in ['T', 'T then A'] then Ctl.Read(Rec);
    end;
}

table 78751 "RR Other"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 78755 "RR Empty"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 78756 "RR Code"
{
    fields { field(1; Id; Code[10]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 78752 "RR Ctl"
{
    SingleInstance = true;
    var
        KeptOwn: Record "RR Row";
        At: Text;
        Kind: Text;
        Log: Text;

    procedure Set(NewPlace: Text; NewKind: Text)
    begin
        At := NewPlace; Kind := NewKind; Log := '';
    end;
    procedure Place(): Text begin exit(At); end;
    procedure Take(): Text begin exit(Log); end;

    // The Next of a FindSet that ran at the place before.
    procedure NextOfKept()
    begin
        if KeptOwn.Next() = 0 then;
    end;

    procedure Read(var Row: Record "RR Row")
    var
        Other: Record "RR Other"; Other2: Record "RR Other"; Own: Record "RR Row"; Empty: Record "RR Empty";
        ByCode: Record "RR Code"; RR: RecordRef; OtherId: RecordId;
    begin
        case Kind of
            'isempty': if Other.IsEmpty() then;
            'filtered isempty': begin Other.SetRange(Id, 9); if Other.IsEmpty() then; end;
            'count': if Other.Count() = 0 then;
            'get': Other.Get(2);
            'findfirst': Other.FindFirst();
            'findset': begin Other.FindSet(); repeat until Other.Next() = 0; end;
            'recordref count': begin RR.Open(Database::"RR Other"); if RR.Count() = 0 then; end;
            'flowfield': Row.CalcFields(Others);
            'own isempty': if Own.IsEmpty() then;
            'own count': if Own.Count() = 0 then;
            'own findset': if Own.FindSet() then repeat until Own.Next() = 0;
            'findlast': Other.FindLast();
            'range isempty': begin Other.SetRange(Id, 1, 2); if Other.IsEmpty() then; end;
            'setfilter isempty': begin Other.SetFilter(Id, '<>9'); if Other.IsEmpty() then; end;
            'filtered count': begin Other.SetRange(Id, 1); if Other.Count() = 0 then; end;
            'get not found': if Other.Get(9) then;
            'descending findfirst': begin Other.Ascending(false); Other.FindFirst(); end;
            'own findfirst': Own.FindFirst();
            'recordref isempty': begin RR.Open(Database::"RR Other"); if RR.IsEmpty() then; end;
            'own recordref count': begin RR.Open(Database::"RR Row"); if RR.Count() = 0 then; end;
            'sum': Row.CalcFields(Total);
            'filtered isempty, found': begin Other.SetRange(Id, 1); if Other.IsEmpty() then; end;
            'empty isempty': if Empty.IsEmpty() then;
            'empty count': if Empty.Count() = 0 then;
            'own findset, auto calc': begin Own.SetAutoCalcFields(Total); if Own.FindSet() then; end;
            'row findset': begin Row.Reset(); if Row.FindSet() then repeat until Row.Next() = 0; end;
            'get recordid': begin Other2.Id := 2; OtherId := Other2.RecordId(); Other.Get(OtherId); end;
            'get code key': ByCode.Get('');
            'kept own findset': if KeptOwn.FindSet() then;
            'findset, insert, next': begin Other.FindSet(); Other2.Id := 100 + Row.Id; Other2.Insert(false); if Other.Next() = 0 then; end;
            'findset, get, next': begin Other.FindSet(); Other.Get(2); if Other.Next() = 0 then; end;
        end;
        Log += Format(Row.Id);
    end;
}

codeunit 78753 "RR Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"RR Row", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure Before(var Rec: Record "RR Row")
    var Ctl: Codeunit "RR Ctl";
    begin
        if Ctl.Place() = 'B' then Ctl.Read(Rec);
    end;
    [EventSubscriber(ObjectType::Table, Database::"RR Row", 'OnAfterDeleteEvent', '', false, false)]
    local procedure After(var Rec: Record "RR Row")
    var Ctl: Codeunit "RR Ctl";
    begin
        if Ctl.Place() = 'A' then Ctl.Read(Rec);
        if Ctl.Place() = 'T then A' then Ctl.NextOfKept();
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseDelete: Boolean)
    begin
        if TableId = Database::"RR Row" then OnDatabaseDelete := true;
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseDelete', '', false, false)]
    local procedure OnDbDelete(RecRef: RecordRef)
    var Ctl: Codeunit "RR Ctl"; Row: Record "RR Row";
    begin
        if Ctl.Place() <> 'd' then exit;
        RecRef.SetTable(Row);
        Ctl.Read(Row);
    end;
}

codeunit 78754 "RR Tests"
{
    Subtype = Test;

    local procedure Seed(Place: Text; Kind: Text)
    var Row: Record "RR Row"; Other: Record "RR Other"; ByCode: Record "RR Code"; Ctl: Codeunit "RR Ctl"; i: Integer;
    begin
        ByCode.DeleteAll(false);
        ByCode.Insert(false);
        Row.DeleteAll(false);
        Other.DeleteAll(false);
        for i := 1 to 3 do begin
            Row.Id := i; Row.Insert(false);
            Other.Id := i; Other.Insert(false);
        end;
        Ctl.Set(Place, Kind);
    end;

    local procedure Check()
    var Ctl: Codeunit "RR Ctl";
    begin
        if Ctl.Take() <> '321' then Error('order %1', Ctl.Take());
    end;

    local procedure Go(Place: Text; Kind: Text; Run: Boolean)
    var Row: Record "RR Row";
    begin
        Seed(Place, Kind);
        Row.Ascending(false);
        Row.DeleteAll(Run);
        Check();
    end;

    [Test]
    procedure Isempty_Before()
    begin
        Go('B', 'isempty', true);
    end;

    [Test]
    procedure Isempty_OnDelete()
    begin
        Go('T', 'isempty', true);
    end;

    [Test]
    procedure Isempty_Database()
    begin
        Go('d', 'isempty', true);
    end;

    [Test]
    procedure Isempty_After()
    begin
        Go('A', 'isempty', true);
    end;

    [Test]
    procedure Isempty_Database_RunTriggerFalse()
    begin
        Go('d', 'isempty', false);
    end;

    [Test]
    procedure FilteredIsempty_Before()
    begin
        Go('B', 'filtered isempty', true);
    end;

    [Test]
    procedure FilteredIsempty_OnDelete()
    begin
        Go('T', 'filtered isempty', true);
    end;

    [Test]
    procedure FilteredIsempty_Database()
    begin
        Go('d', 'filtered isempty', true);
    end;

    [Test]
    procedure FilteredIsempty_After()
    begin
        Go('A', 'filtered isempty', true);
    end;

    [Test]
    procedure FilteredIsempty_Database_RunTriggerFalse()
    begin
        Go('d', 'filtered isempty', false);
    end;

    [Test]
    procedure Count_Before()
    begin
        Go('B', 'count', true);
    end;

    [Test]
    procedure Count_OnDelete()
    begin
        Go('T', 'count', true);
    end;

    [Test]
    procedure Count_Database()
    begin
        Go('d', 'count', true);
    end;

    [Test]
    procedure Count_After()
    begin
        Go('A', 'count', true);
    end;

    [Test]
    procedure Count_Database_RunTriggerFalse()
    begin
        Go('d', 'count', false);
    end;

    [Test]
    procedure Get_Before()
    begin
        Go('B', 'get', true);
    end;

    [Test]
    procedure Get_OnDelete()
    begin
        Go('T', 'get', true);
    end;

    [Test]
    procedure Get_Database()
    begin
        Go('d', 'get', true);
    end;

    [Test]
    procedure Get_After()
    begin
        Go('A', 'get', true);
    end;

    [Test]
    procedure Get_Database_RunTriggerFalse()
    begin
        Go('d', 'get', false);
    end;

    [Test]
    procedure FindFirst_Before()
    begin
        Go('B', 'findfirst', true);
    end;

    [Test]
    procedure FindFirst_OnDelete()
    begin
        Go('T', 'findfirst', true);
    end;

    [Test]
    procedure FindFirst_Database()
    begin
        Go('d', 'findfirst', true);
    end;

    [Test]
    procedure FindFirst_After()
    begin
        Go('A', 'findfirst', true);
    end;

    [Test]
    procedure FindFirst_Database_RunTriggerFalse()
    begin
        Go('d', 'findfirst', false);
    end;

    [Test]
    procedure FindSet_Before()
    begin
        Go('B', 'findset', true);
    end;

    [Test]
    procedure FindSet_OnDelete()
    begin
        Go('T', 'findset', true);
    end;

    [Test]
    procedure FindSet_Database()
    begin
        Go('d', 'findset', true);
    end;

    [Test]
    procedure FindSet_After()
    begin
        Go('A', 'findset', true);
    end;

    [Test]
    procedure FindSet_Database_RunTriggerFalse()
    begin
        Go('d', 'findset', false);
    end;

    [Test]
    procedure RecordRefCount_Before()
    begin
        Go('B', 'recordref count', true);
    end;

    [Test]
    procedure RecordRefCount_OnDelete()
    begin
        Go('T', 'recordref count', true);
    end;

    [Test]
    procedure RecordRefCount_Database()
    begin
        Go('d', 'recordref count', true);
    end;

    [Test]
    procedure RecordRefCount_After()
    begin
        Go('A', 'recordref count', true);
    end;

    [Test]
    procedure RecordRefCount_Database_RunTriggerFalse()
    begin
        Go('d', 'recordref count', false);
    end;

    [Test]
    procedure FlowField_Before()
    begin
        Go('B', 'flowfield', true);
    end;

    [Test]
    procedure FlowField_OnDelete()
    begin
        Go('T', 'flowfield', true);
    end;

    [Test]
    procedure FlowField_Database()
    begin
        Go('d', 'flowfield', true);
    end;

    [Test]
    procedure FlowField_After()
    begin
        Go('A', 'flowfield', true);
    end;

    [Test]
    procedure FlowField_Database_RunTriggerFalse()
    begin
        Go('d', 'flowfield', false);
    end;

    [Test]
    procedure OwnIsempty_Before()
    begin
        Go('B', 'own isempty', true);
    end;

    [Test]
    procedure OwnIsempty_OnDelete()
    begin
        Go('T', 'own isempty', true);
    end;

    [Test]
    procedure OwnIsempty_Database()
    begin
        Go('d', 'own isempty', true);
    end;

    [Test]
    procedure OwnIsempty_After()
    begin
        Go('A', 'own isempty', true);
    end;

    [Test]
    procedure OwnIsempty_Database_RunTriggerFalse()
    begin
        Go('d', 'own isempty', false);
    end;

    [Test]
    procedure OwnCount_Before()
    begin
        Go('B', 'own count', true);
    end;

    [Test]
    procedure OwnCount_OnDelete()
    begin
        Go('T', 'own count', true);
    end;

    [Test]
    procedure OwnCount_Database()
    begin
        Go('d', 'own count', true);
    end;

    [Test]
    procedure OwnCount_After()
    begin
        Go('A', 'own count', true);
    end;

    [Test]
    procedure OwnCount_Database_RunTriggerFalse()
    begin
        Go('d', 'own count', false);
    end;

    [Test]
    procedure OwnFindSet_Before()
    begin
        Go('B', 'own findset', true);
    end;

    [Test]
    procedure OwnFindSet_OnDelete()
    begin
        Go('T', 'own findset', true);
    end;

    [Test]
    procedure OwnFindSet_Database()
    begin
        Go('d', 'own findset', true);
    end;

    [Test]
    procedure OwnFindSet_After()
    begin
        Go('A', 'own findset', true);
    end;

    [Test]
    procedure OwnFindSet_Database_RunTriggerFalse()
    begin
        Go('d', 'own findset', false);
    end;

    [Test]
    procedure Next_FindLast()
    begin
        Go('T', 'findlast', true);
    end;

    [Test]
    procedure Next_RangeIsempty()
    begin
        Go('T', 'range isempty', true);
    end;

    [Test]
    procedure Next_SetFilterIsempty()
    begin
        Go('T', 'setfilter isempty', true);
    end;

    [Test]
    procedure Next_FilteredCount()
    begin
        Go('T', 'filtered count', true);
    end;

    [Test]
    procedure Next_GetNotFound()
    begin
        Go('T', 'get not found', true);
    end;

    [Test]
    procedure Next_DescendingFindFirst()
    begin
        Go('T', 'descending findfirst', true);
    end;

    [Test]
    procedure Next_OwnFindFirst()
    begin
        Go('T', 'own findfirst', true);
    end;

    [Test]
    procedure Next_RecordRefIsempty()
    begin
        Go('T', 'recordref isempty', true);
    end;

    [Test]
    procedure Next_OwnRecordRefCount()
    begin
        Go('T', 'own recordref count', true);
    end;

    [Test]
    procedure Next_Sum()
    begin
        Go('T', 'sum', true);
    end;

    [Test]
    procedure Next_RunTriggerFalseBeforeEvent()
    begin
        Go('B', 'get', false);
    end;

    [Test]
    procedure Next_RunTriggerFalseAfterEvent()
    begin
        Go('A', 'get', false);
    end;

    [Test]
    procedure Next_CallerRecordRef()
    var Row: Record "RR Row"; RR: RecordRef;
    begin
        Seed('T', 'get');
        RR.Open(Database::"RR Row");
        RR.Ascending(false);
        RR.DeleteAll(true);
        Check();
    end;

    [Test]
    procedure Next_CallerFiltered()
    var Row: Record "RR Row"; RR: RecordRef;
    begin
        Seed('T', 'get');
        Row.SetRange(Id, 1, 3);
        Row.Ascending(false);
        Row.DeleteAll(true);
        Check();
    end;

    [Test]
    procedure Next_CallerMarkedOnly()
    var Row: Record "RR Row"; RR: RecordRef;
    begin
        Seed('T', 'get');
        if Row.FindSet() then
            repeat Row.Mark(true); until Row.Next() = 0;
        Row.MarkedOnly(true);
        Row.Ascending(false);
        Row.DeleteAll(true);
        Check();
    end;

    [Test]
    procedure Next_CallerKeyFieldSetAscending()
    var Row: Record "RR Row"; RR: RecordRef;
    begin
        Seed('T', 'get');
        Row.SetAscending(Id, false);
        Row.DeleteAll(true);
        Check();
    end;

    [Test]
    procedure FilteredIsemptyFound_OnDelete()
    begin
        Go('T', 'filtered isempty, found', true);
    end;

    [Test]
    procedure EmptyIsempty_OnDelete()
    begin
        Go('T', 'empty isempty', true);
    end;

    [Test]
    procedure EmptyCount_OnDelete()
    begin
        Go('T', 'empty count', true);
    end;

    [Test]
    procedure Next_OwnFindSetAutoCalc()
    begin
        Go('T', 'own findset, auto calc', true);
    end;

    [Test]
    procedure Next_OwnThroughRec()
    begin
        Go('T', 'row findset', true);
    end;

    [Test]
    procedure Next_GetRecordId()
    begin
        Go('T', 'get recordid', true);
    end;

    [Test]
    procedure Next_GetCodeKey()
    begin
        Go('T', 'get code key', true);
    end;

    [Test]
    procedure Next_FindSetGetNext()
    begin
        Go('T', 'findset, get, next', true);
    end;

    [Test]
    procedure Next_FindSetThenNextAfterDelete()
    begin
        Go('T then A', 'kept own findset', true);
    end;

    [Test]
    procedure Next_FindSetInsertNext()
    begin
        Go('T', 'findset, insert, next', true);
    end;
}
