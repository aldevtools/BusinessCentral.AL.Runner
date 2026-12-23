// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-events-in-al
// Scope: in-scope
// Fixtures used: none; the objects of the ByValueSubscriber*Tests.al probes.
// singleinstance-shared-on-purpose: "BVM Log" only carries what a subscriber saw to the test that raised the event; every
// test clears it first, so no test reads what another codeunit left.

table 51220 "BVM Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
        field(3; Status; Option) { OptionMembers = Open,Posted; }
        field(4; Amount; Decimal) { }
        field(5; "Day Filter"; Date) { FieldClass = FlowFilter; }
        field(6; Total; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("BVM Entry".Qty where("Row Id" = field(Id), Day = field("Day Filter")));
            Editable = false;
        }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByName; Name) { }
    }
}

table 51221 "BVM Entry"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Row Id"; Integer) { }
        field(3; Day; Date) { }
        field(4; Qty; Decimal) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 51222 "BVM Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Kind; Option) { OptionMembers = Open,Posted; }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

codeunit 51229 "BVM Log"
{
    SingleInstance = true;

    var
        Entries: Dictionary of [Text, Text];
        CurrentMode: Text;

    procedure Put(Slot: Text; Value: Text)
    begin
        Entries.Set(Slot, Value);
    end;

    procedure Take(Slot: Text): Text
    var
        Value: Text;
    begin
        if not Entries.Get(Slot, Value) then
            exit('(not called)');
        exit(Value);
    end;

    procedure Reset()
    begin
        Clear(Entries);
        CurrentMode := '';
    end;

    procedure SetMode(NewMode: Text)
    begin
        CurrentMode := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(CurrentMode);
    end;
}

codeunit 51230 "BVM Describe"
{
    // Takes the record by var: describing adds no by-value hop of its own.
    procedure State(var R: Record "BVM Row") Res: Text
    var
        G: Integer;
        Grp: Integer;
        MarkedCount: Integer;
        WasMarkedOnly: Boolean;
        F: Text;
    begin
        Res := StrSubstNo('temp=%1 co=%2 loaded=%3%4 iso=%5', R.IsTemporary(), CompanyOf(R), R.AreFieldsLoaded(Name), R.AreFieldsLoaded(Amount), R.ReadIsolation);
        Res += StrSubstNo(' row=%1/%2/%3/%4', R.Id, R.Name, R.Status, R.Amount);
        Grp := R.FilterGroup();
        for G := -1 to 7 do begin
            R.FilterGroup(G);
            F := R.GetFilters();
            if F <> '' then
                Res += StrSubstNo(' g%1={%2}', G, F);
        end;
        R.FilterGroup(Grp);
        Res += StrSubstNo(' grp=%1 key=%2 asc=%3 view=%4 n=%5', Grp, R.CurrentKey(), R.Ascending(), R.GetView(), R.Count());
        WasMarkedOnly := R.MarkedOnly();
        Res += StrSubstNo(' mark=%1 mo=%2', R.Mark(), WasMarkedOnly);
        R.MarkedOnly(true);
        MarkedCount := R.Count();
        R.MarkedOnly(WasMarkedOnly);
        Res += StrSubstNo(' marked=%1 total=%2', MarkedCount, R.Total);
    end;

    local procedure CompanyOf(var R: Record "BVM Row"): Text
    begin
        if R.CurrentCompany() = CompanyName() then
            exit('session');
        exit('other');
    end;

    // What a subscriber does with its record: reads from the handed position, then changes it.
    procedure Reads(var R: Record "BVM Row") Res: Text
    var
        Other: Record "BVM Row";
    begin
        Res := StrSubstNo('next=%1:%2', R.Next(), R.Id);
        Res += StrSubstNo(' find=%1:%2', R.Find('='), R.Id);
        Res += StrSubstNo(' first=%1:%2', R.FindFirst(), R.Id);
        Res += StrSubstNo(' get3=%1', R.Get(3));
        Res += StrSubstNo(' total=%1 loaded=%2', R.Total, R.AreFieldsLoaded(Amount));
        R.CalcFields(Total);
        Res += ' calc=' + Format(R.Total);
        R.SetRange(Status, R.Status::Open);
        Other.CopyFilters(R);
        Res += StrSubstNo(' copied={%1}', Other.GetFilters());
        R.Name := 'SUB';
        R.Mark(true);
    end;

    // Temporary rows: change and add rows through the handed record.
    procedure ChangeRows(var R: Record "BVM Row" temporary) Res: Text
    begin
        R.Reset();
        Res := 'before=' + Format(R.Count());
        if R.Get(2) then begin
            R.Amount := 999;
            R.Modify();
        end;
        if R.Get(4) then
            R.Delete();
        R.Init();
        R.Id := 9;
        R.Name := 'NEW';
        R.Insert();
        Res += ' after=' + Format(R.Count());
    end;

    procedure Rows(var R: Record "BVM Row" temporary) Res: Text
    var
        C: Record "BVM Row" temporary;
    begin
        C.Copy(R, true);
        C.Reset();
        if C.FindSet() then
            repeat
                Res += StrSubstNo('%1/%2/%3 ', C.Id, C.Name, C.Amount);
            until C.Next() = 0;
    end;

    procedure Other(): Text
    var
        R: Record "BVM Row";
    begin
        R.FilterGroup(1);
        exit(StrSubstNo('g1={%1} n=%2', R.GetFilters(), R.Count()));
    end;

    procedure Sub(var R: Record "BVM Row")
    var
        Log: Codeunit "BVM Log";
    begin
        Log.Put('sub', State(R));
        Log.Put('reads', Reads(R));
    end;

    // Reads rows through the handed record without CalcFields: does it calculate Total by itself?
    procedure Setting(var R: Record "BVM Row") Res: Text
    begin
        R.Reset();
        Res := StrSubstNo('get=%1:%2', R.Get(3), R.Total);
        R.SetRange(Id, 3);
        Res += StrSubstNo(' findfirst=%1:%2', R.FindFirst(), R.Total);
        Res += StrSubstNo(' findset=%1:%2', R.FindSet(), R.Total);
        Res += StrSubstNo(' find=%1:%2', R.Find('='), R.Total);
    end;
}

codeunit 51231 "BVM Pub"
{
    var
        GlobalRow: Record "BVM Row";

    procedure RaiseBase(var R: Record "BVM Row"; AsVar: Boolean)
    begin
        if AsVar then
            OnBaseVar(R)
        else
            OnBase(R);
    end;

    procedure RaiseGlobalVar(var R: Record "BVM Row"; AsVar: Boolean)
    begin
        if AsVar then
            OnGlobalVarVar(R)
        else
            OnGlobalVar(R);
    end;

    procedure RaiseIsolated(var R: Record "BVM Row"; AsVar: Boolean)
    begin
        if AsVar then
            OnIsolatedVar(R)
        else
            OnIsolated(R);
    end;

    procedure RaiseBusiness(var R: Record "BVM Row"; AsVar: Boolean)
    begin
        if AsVar then
            OnBusinessVar(R)
        else
            OnBusiness(R);
    end;

    procedure RaiseCommit(var R: Record "BVM Row"; AsVar: Boolean)
    begin
        if AsVar then
            OnCommitVar(R)
        else
            OnCommit(R);
    end;

    procedure RaisePublic(var R: Record "BVM Row"; AsVar: Boolean)
    begin
        if AsVar then
            OnPublicVar(R)
        else
            OnPublic(R);
    end;

    procedure RaiseInternal(var R: Record "BVM Row"; AsVar: Boolean)
    begin
        if AsVar then
            OnInternalVar(R)
        else
            OnInternal(R);
    end;

    procedure RaisePublicBusiness(var R: Record "BVM Row"; AsVar: Boolean)
    begin
        if AsVar then
            OnPublicBusinessVar(R)
        else
            OnPublicBusiness(R);
    end;

    procedure RaiseSender(var R: Record "BVM Row"; AsVar: Boolean)
    begin
        if AsVar then
            OnSenderVar(R)
        else
            OnSender(R);
    end;

    procedure RaiseVarPub(var R: Record "BVM Row")
    begin
        OnVarPub(R);
    end;

    [TryFunction]
    procedure TryRaise(var R: Record "BVM Row"; AsVar: Boolean)
    begin
        RaiseBase(R, AsVar);
    end;

    procedure RaiseFromValue(R: Record "BVM Row"; AsVar: Boolean)
    begin
        RaiseBase(R, AsVar);
    end;

    procedure RaiseFromTwoValues(R: Record "BVM Row"; AsVar: Boolean)
    begin
        RaiseFromValue(R, AsVar);
    end;

    procedure RaiseGlobal(AsVar: Boolean) After: Text
    var
        D: Codeunit "BVM Describe";
    begin
        GlobalRow.Reset();
        GlobalRow.ClearMarks();
        GlobalRow.MarkedOnly(false);
        GlobalRow.SetRange(Status, GlobalRow.Status::Open);
        GlobalRow.SetCurrentKey(Name);
        GlobalRow.FindFirst();
        GlobalRow.Mark(true);
        if AsVar then
            OnBaseVar(GlobalRow)
        else
            OnBase(GlobalRow);
        After := D.State(GlobalRow);
    end;

    procedure RaiseResult()
    begin
        OnBase(MakeRow());
    end;

    procedure RaiseResultVar()
    var
        R: Record "BVM Row";
    begin
        R := MakeRow();
        OnBaseVar(R);
    end;

    local procedure MakeRow() R: Record "BVM Row"
    begin
        R.SetRange(Status, R.Status::Open);
        R.SetCurrentKey(Name);
        R.FindFirst();
        R.Mark(true);
    end;

    procedure RaiseTemp(var R: Record "BVM Row" temporary; AsVar: Boolean)
    begin
        if AsVar then
            OnTempVar(R)
        else
            OnTemp(R);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnBase(R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnBaseVar(var R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, true)]
    local procedure OnGlobalVar(R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, true)]
    local procedure OnGlobalVarVar(var R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnIsolated(R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnIsolatedVar(var R: Record "BVM Row")
    begin
    end;

    [BusinessEvent(false)]
    local procedure OnBusiness(R: Record "BVM Row")
    begin
    end;

    [BusinessEvent(false)]
    local procedure OnBusinessVar(var R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    [CommitBehavior(CommitBehavior::Ignore)]
    local procedure OnCommit(R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    [CommitBehavior(CommitBehavior::Ignore)]
    local procedure OnCommitVar(var R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnPublic(R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnPublicVar(var R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    internal procedure OnInternal(R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    internal procedure OnInternalVar(var R: Record "BVM Row")
    begin
    end;

    [BusinessEvent(false)]
    procedure OnPublicBusiness(R: Record "BVM Row")
    begin
    end;

    [BusinessEvent(false)]
    procedure OnPublicBusinessVar(var R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(true, false)]
    local procedure OnSender(R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(true, false)]
    local procedure OnSenderVar(var R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnVarPub(var R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnTemp(R: Record "BVM Row" temporary)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnTempVar(var R: Record "BVM Row" temporary)
    begin
    end;
}

codeunit 51232 "BVM Pub Single"
{
    SingleInstance = true;

    procedure RaiseSingle(var R: Record "BVM Row"; AsVar: Boolean)
    begin
        if AsVar then
            OnSingleVar(R)
        else
            OnSingle(R);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSingle(R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSingleVar(var R: Record "BVM Row")
    begin
    end;
}

codeunit 51233 "BVM Pub Props"
{
    Access = Internal;
    Permissions = tabledata "BVM Row" = rimd;

    procedure RaiseProps(var R: Record "BVM Row"; AsVar: Boolean)
    begin
        if AsVar then
            OnPropsVar(R)
        else
            OnProps(R);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnProps(R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPropsVar(var R: Record "BVM Row")
    begin
    end;
}

codeunit 51242 "BVM Pub Kinds"
{
    procedure RaiseSubSingle(var R: Record "BVM Row"; AsVar: Boolean)
    begin
        if AsVar then
            OnSubSingleVar(R)
        else
            OnSubSingle(R);
    end;

    procedure RaiseSubManual(var R: Record "BVM Row"; AsVar: Boolean)
    begin
        if AsVar then
            OnSubManualVar(R)
        else
            OnSubManual(R);
    end;

    procedure RaiseSubProps(var R: Record "BVM Row"; AsVar: Boolean)
    begin
        if AsVar then
            OnSubPropsVar(R)
        else
            OnSubProps(R);
    end;

    procedure RaiseSubSkip(var R: Record "BVM Row"; AsVar: Boolean)
    begin
        if AsVar then
            OnSubSkipVar(R)
        else
            OnSubSkip(R);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSubSingle(R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSubSingleVar(var R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSubManual(R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSubManualVar(var R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSubProps(R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSubPropsVar(var R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSubSkip(R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSubSkipVar(var R: Record "BVM Row")
    begin
    end;

    procedure RaiseMixed(var R: Record "BVM Row"; AsVar: Boolean)
    begin
        if AsVar then
            OnMixedVar(R)
        else
            OnMixed(R);
    end;

    procedure RaiseSetting(var R: Record "BVM Row"; AsVar: Boolean)
    begin
        if AsVar then
            OnSettingVar(R)
        else
            OnSetting(R);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnMixed(R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnMixedVar(var R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSetting(R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSettingVar(var R: Record "BVM Row")
    begin
    end;
}

codeunit 51234 "BVM Runner"
{
    TableNo = "BVM Row";

    trigger OnRun()
    var
        Log: Codeunit "BVM Log";
    begin
        if Log.Mode() = 'var' then
            OnRunVar(Rec)
        else
            OnRunValue(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRunValue(R: Record "BVM Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRunVar(var R: Record "BVM Row")
    begin
    end;
}

codeunit 51235 "BVM Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnBase', '', false, false)]
    local procedure HBase(R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnBaseVar', '', false, false)]
    local procedure HBaseVar(var R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnGlobalVar', '', false, false)]
    local procedure HGlobalVar(R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnGlobalVarVar', '', false, false)]
    local procedure HGlobalVarVar(var R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnIsolated', '', false, false)]
    local procedure HIsolated(R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnIsolatedVar', '', false, false)]
    local procedure HIsolatedVar(var R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnBusiness', '', false, false)]
    local procedure HBusiness(R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnBusinessVar', '', false, false)]
    local procedure HBusinessVar(var R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnCommit', '', false, false)]
    local procedure HCommit(R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnCommitVar', '', false, false)]
    local procedure HCommitVar(var R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnPublic', '', false, false)]
    local procedure HPublic(R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnPublicVar', '', false, false)]
    local procedure HPublicVar(var R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnInternal', '', false, false)]
    local procedure HInternal(R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnInternalVar', '', false, false)]
    local procedure HInternalVar(var R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnPublicBusiness', '', false, false)]
    local procedure HPublicBusiness(R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnPublicBusinessVar', '', false, false)]
    local procedure HPublicBusinessVar(var R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub Single", 'OnSingle', '', false, false)]
    local procedure HSingle(R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub Single", 'OnSingleVar', '', false, false)]
    local procedure HSingleVar(var R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub Props", 'OnProps', '', false, false)]
    local procedure HProps(R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub Props", 'OnPropsVar', '', false, false)]
    local procedure HPropsVar(var R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnSender', '', false, false)]
    local procedure HOnSender(Sender: Codeunit "BVM Pub"; R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnSenderVar', '', false, false)]
    local procedure HOnSenderVar(Sender: Codeunit "BVM Pub"; var R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnVarPub', '', false, false)]
    local procedure HOnVarPub(R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Runner", 'OnRunValue', '', false, false)]
    local procedure HOnRunValue(R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Runner", 'OnRunVar', '', false, false)]
    local procedure HOnRunVar(var R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Fresh View Tests", 'OnFromTest', '', false, false)]
    local procedure HOnFromTest(R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Fresh View Tests", 'OnFromTestVar', '', false, false)]
    local procedure HOnFromTestVar(var R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnTemp', '', false, false)]
    local procedure HOnTemp(R: Record "BVM Row" temporary)
    var
        D: Codeunit "BVM Describe";
        Log: Codeunit "BVM Log";
    begin
        D.Sub(R);
        Log.Put('change', D.ChangeRows(R));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub", 'OnTempVar', '', false, false)]
    local procedure HOnTempVar(var R: Record "BVM Row" temporary)
    var
        D: Codeunit "BVM Describe";
        Log: Codeunit "BVM Log";
    begin
        D.Sub(R);
        Log.Put('change', D.ChangeRows(R));
    end;
}

codeunit 51236 "BVM Sub Single"
{
    SingleInstance = true;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub Kinds", 'OnSubSingle', '', false, false)]
    local procedure HSubSingle(R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub Kinds", 'OnSubSingleVar', '', false, false)]
    local procedure HSubSingleVar(var R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;
}

codeunit 51237 "BVM Sub Manual"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub Kinds", 'OnSubManual', '', false, false)]
    local procedure HSubManual(R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub Kinds", 'OnSubManualVar', '', false, false)]
    local procedure HSubManualVar(var R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub Kinds", 'OnMixed', '', false, false)]
    local procedure HOnMixed(R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
        Log: Codeunit "BVM Log";
    begin
        Log.Put('manual', D.State(R));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub Kinds", 'OnMixedVar', '', false, false)]
    local procedure HOnMixedVar(var R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
        Log: Codeunit "BVM Log";
    begin
        Log.Put('manual', D.State(R));
    end;
}

codeunit 51238 "BVM Sub Props"
{
    Access = Internal;
    Permissions = tabledata "BVM Row" = rimd;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub Kinds", 'OnSubProps', '', false, false)]
    local procedure HSubProps(R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub Kinds", 'OnSubPropsVar', '', false, false)]
    local procedure HSubPropsVar(var R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;
}

codeunit 51239 "BVM Sub Skip"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub Kinds", 'OnSubSkip', '', true, true)]
    local procedure HSubSkip(R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub Kinds", 'OnSubSkipVar', '', true, true)]
    local procedure HSubSkipVar(var R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub Kinds", 'OnMixed', '', false, false)]
    local procedure HOnMixed(R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub Kinds", 'OnMixedVar', '', false, false)]
    local procedure HOnMixedVar(var R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
    begin
        D.Sub(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub Kinds", 'OnSetting', '', false, false)]
    local procedure HOnSetting(R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
        Log: Codeunit "BVM Log";
    begin
        Log.Put('setting', D.Setting(R));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVM Pub Kinds", 'OnSettingVar', '', false, false)]
    local procedure HOnSettingVar(var R: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
        Log: Codeunit "BVM Log";
    begin
        Log.Put('setting', D.Setting(R));
    end;
}

codeunit 51240 "BVM Sub Element"
{
    [EventSubscriber(ObjectType::Table, Database::"BVM Row", 'OnBeforeValidateEvent', 'Name', false, false)]
    local procedure ValidateByValue(Rec: Record "BVM Row"; xRec: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
        Log: Codeunit "BVM Log";
    begin
        if Log.Mode() <> 'validate' then
            exit;
        Log.Put('xrec', D.State(xRec));
        D.Sub(Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVM Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure InsertByValue(Rec: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
        Log: Codeunit "BVM Log";
    begin
        if Log.Mode() = 'insert' then
            D.Sub(Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVM Row", 'OnAfterModifyEvent', '', false, false)]
    local procedure ModifyVar(var Rec: Record "BVM Row")
    var
        D: Codeunit "BVM Describe";
        Log: Codeunit "BVM Log";
    begin
        if Log.Mode() = 'modify var' then
            D.Sub(Rec);
    end;
}

page 51259 "BVM Heads"
{
    PageType = List;
    SourceTable = "BVM Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
            }
            part(Part; "BVM Part")
            {
                ApplicationArea = All;
                SubPageLink = Status = field(Kind);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Lines)
            {
                ApplicationArea = All;
                RunObject = page "BVM Lines";
                RunPageLink = Status = field(Kind);
            }
        }
    }
}

page 51262 "BVM Lines"
{
    PageType = List;
    SourceTable = "BVM Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(RaiseValue)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Pub: Codeunit "BVM Pub";
                    D: Codeunit "BVM Describe";
                    Log: Codeunit "BVM Log";
                begin
                    Pub.RaiseBase(Rec, false);
                    Log.Put('caller', D.State(Rec));
                end;
            }
            action(RaiseVarAction)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Pub: Codeunit "BVM Pub";
                    D: Codeunit "BVM Describe";
                    Log: Codeunit "BVM Log";
                begin
                    Pub.RaiseBase(Rec, true);
                    Log.Put('caller', D.State(Rec));
                end;
            }
        }
    }
}

page 51261 "BVM Part"
{
    PageType = ListPart;
    SourceTable = "BVM Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(RaiseValue)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Pub: Codeunit "BVM Pub";
                    D: Codeunit "BVM Describe";
                    Log: Codeunit "BVM Log";
                begin
                    Pub.RaiseBase(Rec, false);
                    Log.Put('caller', D.State(Rec));
                end;
            }
            action(RaiseVarAction)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Pub: Codeunit "BVM Pub";
                    D: Codeunit "BVM Describe";
                    Log: Codeunit "BVM Log";
                begin
                    Pub.RaiseBase(Rec, true);
                    Log.Put('caller', D.State(Rec));
                end;
            }
        }
    }
}
