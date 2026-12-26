table 50150 "BVX Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
        field(3; Qty; Integer) { }
        field(4; Note; Text[30]) { }
        field(5; Total; Integer) { FieldClass = FlowField; CalcFormula = sum("BVX Line".Amt where(RowId = field(Id))); }
    }
    keys { key(PK; Id) { Clustered = true; } key(Q; Qty) { } }

    procedure TakeStored(R: Record "BVX Row")
    var
        Log: Codeunit "BVX Log";
    begin
        Log.Look('tab', R);
    end;

    procedure TakeTemp(R: Record "BVX Row" temporary)
    var
        Log: Codeunit "BVX Log";
    begin
        Log.Look('tab', R);
    end;

    procedure Raise(var Given: Record "BVX Row"; ToTemp: Boolean)
    begin
        if ToTemp then
            OnTabTemp(Given, Given)
        else
            OnTab(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnTab(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnTabTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
    end;
}

table 50151 "BVX Line"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; RowId; Integer) { }
        field(3; Amt; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

tableextension 50150 "BVX Row Ext" extends "BVX Row"
{
    procedure TakeStoredX(R: Record "BVX Row")
    var
        Log: Codeunit "BVX Log";
    begin
        Log.Look('tabx', R);
    end;

    procedure TakeTempX(R: Record "BVX Row" temporary)
    var
        Log: Codeunit "BVX Log";
    begin
        Log.Look('tabx', R);
    end;

    procedure RaiseOneX(var Given: Record "BVX Row")
    begin
        OnTabExtOne(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnTabExtOne(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
    end;

    procedure RaiseX(var Given: Record "BVX Row"; ToTemp: Boolean)
    begin
        if ToTemp then
            OnTabExtTemp(Given, Given)
        else
            OnTabExt(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnTabExt(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnTabExtTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
    end;
}

page 50150 "BVX Page"
{
    PageType = List;
    SourceTable = "BVX Line";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } } } }

    procedure TakeStored(R: Record "BVX Row")
    var
        Log: Codeunit "BVX Log";
    begin
        Log.Look('pag', R);
    end;

    procedure TakeTemp(R: Record "BVX Row" temporary)
    var
        Log: Codeunit "BVX Log";
    begin
        Log.Look('pag', R);
    end;

    procedure RaiseOne(var Given: Record "BVX Row")
    begin
        OnPagOne(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPagOne(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
    end;

    procedure Raise(var Given: Record "BVX Row"; ToTemp: Boolean)
    begin
        if ToTemp then
            OnPagTemp(Given, Given)
        else
            OnPag(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPag(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPagTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
    end;
}

pageextension 50150 "BVX Page Ext" extends "BVX Page"
{
    procedure TakeStoredX(R: Record "BVX Row")
    var
        Log: Codeunit "BVX Log";
    begin
        Log.Look('pagx', R);
    end;

    procedure TakeTempX(R: Record "BVX Row" temporary)
    var
        Log: Codeunit "BVX Log";
    begin
        Log.Look('pagx', R);
    end;

    procedure RaiseOneX(var Given: Record "BVX Row")
    begin
        OnPagExtOne(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPagExtOne(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
    end;

    procedure RaiseX(var Given: Record "BVX Row"; ToTemp: Boolean)
    begin
        if ToTemp then
            OnPagExtTemp(Given, Given)
        else
            OnPagExt(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPagExt(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPagExtTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
    end;
}

report 50150 "BVX Report"
{
    ProcessingOnly = true;
    dataset { dataitem(L; "BVX Line") { } }

    procedure TakeStored(R: Record "BVX Row")
    var
        Log: Codeunit "BVX Log";
    begin
        Log.Look('rep', R);
    end;

    procedure TakeTemp(R: Record "BVX Row" temporary)
    var
        Log: Codeunit "BVX Log";
    begin
        Log.Look('rep', R);
    end;

    procedure RaiseOne(var Given: Record "BVX Row")
    begin
        OnRepOne(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRepOne(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
    end;

    procedure Raise(var Given: Record "BVX Row"; ToTemp: Boolean)
    begin
        if ToTemp then
            OnRepTemp(Given, Given)
        else
            OnRep(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRep(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRepTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
    end;
}

reportextension 50150 "BVX Report Ext" extends "BVX Report"
{
    procedure TakeStoredX(R: Record "BVX Row")
    var
        Log: Codeunit "BVX Log";
    begin
        Log.Look('repx', R);
    end;

    procedure TakeTempX(R: Record "BVX Row" temporary)
    var
        Log: Codeunit "BVX Log";
    begin
        Log.Look('repx', R);
    end;

    procedure RaiseOneX(var Given: Record "BVX Row")
    begin
        OnRepExtOne(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRepExtOne(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
    end;

    procedure RaiseX(var Given: Record "BVX Row"; ToTemp: Boolean)
    begin
        if ToTemp then
            OnRepExtTemp(Given, Given)
        else
            OnRepExt(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRepExt(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRepExtTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
    end;
}

xmlport 50150 "BVX Port"
{
    schema { textelement(Root) { tableelement(L; "BVX Line") { fieldelement(Id; L.Id) { } } } }

    procedure TakeStored(R: Record "BVX Row")
    var
        Log: Codeunit "BVX Log";
    begin
        Log.Look('xml', R);
    end;

    procedure TakeTemp(R: Record "BVX Row" temporary)
    var
        Log: Codeunit "BVX Log";
    begin
        Log.Look('xml', R);
    end;

    procedure RaiseOne(var Given: Record "BVX Row")
    begin
        OnXmlOne(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnXmlOne(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
    end;

    procedure Raise(var Given: Record "BVX Row"; ToTemp: Boolean)
    begin
        if ToTemp then
            OnXmlTemp(Given, Given)
        else
            OnXml(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnXml(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnXmlTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
    end;
}

query 50150 "BVX Query"
{
    elements { dataitem(L; "BVX Line") { column(Id; Id) { } } }

    procedure TakeStored(R: Record "BVX Row")
    var
        Log: Codeunit "BVX Log";
    begin
        Log.Look('que', R);
    end;

    procedure TakeTemp(R: Record "BVX Row" temporary)
    var
        Log: Codeunit "BVX Log";
    begin
        Log.Look('que', R);
    end;

    procedure RaiseOne(var Given: Record "BVX Row")
    begin
        OnQueOne(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnQueOne(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
    end;

    procedure Raise(var Given: Record "BVX Row"; ToTemp: Boolean)
    begin
        if ToTemp then
            OnQueTemp(Given, Given)
        else
            OnQue(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnQue(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnQueTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
    end;
}

interface "BVX Take"
{
    procedure TakeStored(R: Record "BVX Row");
    procedure TakeTemp(R: Record "BVX Row" temporary);
}

codeunit 50150 "BVX Taker" implements "BVX Take"
{
    procedure TakeStored(R: Record "BVX Row")
    var
        Log: Codeunit "BVX Log";
    begin
        Log.Look('cod', R);
    end;

    procedure TakeTemp(R: Record "BVX Row" temporary)
    var
        Log: Codeunit "BVX Log";
    begin
        Log.Look('cod', R);
    end;

    procedure Raise(var Given: Record "BVX Row"; ToTemp: Boolean)
    begin
        if ToTemp then
            OnCodTemp(Given, Given)
        else
            OnCod(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnCod(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnCodTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
    end;
}

codeunit 50151 "BVX Log"
{
    SingleInstance = true;

    var
        Buffer: Text;
        Act: Integer;
        Turn: Integer;
        OwnLoad: Boolean;

    procedure Start(NewAct: Integer; NewOwnLoad: Boolean)
    begin
        Buffer := '';
        Act := NewAct;
        OwnLoad := NewOwnLoad;
        Turn := 0;
    end;

    procedure Add(T: Text)
    begin
        Buffer += T;
    end;

    procedure All(): Text
    begin
        exit(Buffer);
    end;

    /// The state of the copy, then what its own reads give. AreFieldsLoaded goes first: reading a field can load it.
    procedure Look(Who: Text; var R: Record "BVX Row")
    begin
        // Act 22: the second subscriber reads nothing, so only the third copy asks.
        if (Act = 22) and (Who = 'B') then
            exit;
        if Act = 21 then begin
            R.Get(1);
            R.Reset();
            Buffer += Who + '(' + Loaded(R) + ') ';
            exit;
        end;
        State(Who, R);
        if Act = 20 then
            Groups(R);
        if OwnLoad then
            R.SetLoadFields(Qty);
        if R.IsTemporary() then begin
            R.Id := 3;
            R.Txt := 'temp3';
            if R.Insert() then;
        end;
        if R.Get(3) then
            Buffer += ' get:' + Loaded(R) + ' tot=' + Format(R.Total);
        if R.FindFirst() then
            Buffer += ' first:' + Format(R.Id) + Loaded(R) + ' tot=' + Format(R.Total);
        Buffer += ') ';
    end;

    /// The filter group the record stands in, then the filters of the groups the prepared cells set.
    local procedure Groups(var R: Record "BVX Row")
    var
        Standing: Integer;
        Group: Integer;
    begin
        Standing := R.FilterGroup();
        Buffer += ' fg=' + Format(Standing);
        for Group := 0 to 2 do begin
            R.FilterGroup(2 * Group);
            Buffer += ' g' + Format(2 * Group) + '=' + R.GetFilters();
        end;
        R.FilterGroup(Standing);
    end;

    /// The state of the caller's record after the call, without a read of its own.
    procedure Caller(var R: Record "BVX Row")
    begin
        State('caller', R);
        Buffer += ')';
    end;

    local procedure State(Who: Text; var R: Record "BVX Row")
    begin
        Buffer += Who + '(' + Loaded(R) + ' id=' + Format(R.Id) + ' txt=' + R.Txt + ' tot=' + Format(R.Total);
        Buffer += ' f=' + R.GetFilters() + ' key=' + R.CurrentKey() + ' asc=' + Format(R.Ascending(), 0, 9) + ' n=' + Format(R.Count());
        Buffer += ' mo=' + Format(R.MarkedOnly(), 0, 9);
        if R.CurrentCompany() <> CompanyName() then
            Buffer += ' other';
    end;

    procedure Loaded(var R: Record "BVX Row") T: Text
    begin
        T := ' ld=';
        if R.AreFieldsLoaded(Txt) then
            T += 'T';
        if R.AreFieldsLoaded(Qty) then
            T += 'Q';
        if R.AreFieldsLoaded(Note) then
            T += 'N';
    end;

    /// What the first two subscribers do with the caller's record.
    procedure Change(var Given: Record "BVX Row")
    begin
        Turn += 1;
        if Turn > 2 then
            exit;
        case Act of
            1:
                Given.Txt := 'turn' + Format(Turn);
            2:
                Given.SetRange(Qty, 10 * Turn, 30);
            3:
                Given.Get(Turn + 1);
            4:
                begin
                    Given.SetLoadFields(Txt);
                    Given.Get(2);
                end;
            5:
                if Turn = 1 then
                    Given.ChangeCompany(OtherCompany())
                else
                    Given.ChangeCompany(CompanyName());
            6:
                begin
                    Given.Id := 10 + Turn;
                    Given.Insert();
                end;
            7:
                Given.DeleteAll();
            8:
                begin
                    Given.SetCurrentKey(Qty);
                    Given.Ascending(false);
                end;
            9:
                begin
                    Given.SetAutoCalcFields(Total);
                    Given.Get(Turn + 1);
                end;
            10:
                begin
                    Given.Mark(true);
                    Given.MarkedOnly(true);
                end;
            11:
                Given.CalcFields(Total);
            22:
                if Turn = 1 then begin
                    Given.SetLoadFields();
                    Given.Get(1);
                end;
            12:
                begin
                    Given.SetLoadFields(Txt);
                    Given.Get(1);
                end;
            13:
                begin
                    Given.FilterGroup(2 * Turn);
                    Given.SetRange(Qty, 10 + 10 * Turn, 30);
                    Given.FilterGroup(0);
                end;
        end;
    end;

    procedure OtherCompany(): Text[30]
    var
        Company: Record Company;
    begin
        Company.SetFilter(Name, '<>%1', CompanyName());
        Company.FindFirst();
        exit(CopyStr(Company.Name, 1, 30));
    end;
}

codeunit 50152 "BVX Sub A"
{
    var
        Log: Codeunit "BVX Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVX Taker", 'OnCod', '', false, false)]
    local procedure TakeOnCod(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('A', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVX Taker", 'OnCodTemp', '', false, false)]
    local procedure TakeOnCodTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('A', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVX Row", 'OnTab', '', false, false)]
    local procedure TakeOnTab(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('A', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVX Row", 'OnTabTemp', '', false, false)]
    local procedure TakeOnTabTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('A', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Page, Page::"BVX Page", 'OnPag', '', false, false)]
    local procedure TakeOnPag(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('A', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Page, Page::"BVX Page", 'OnPagTemp', '', false, false)]
    local procedure TakeOnPagTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('A', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Report, Report::"BVX Report", 'OnRep', '', false, false)]
    local procedure TakeOnRep(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('A', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Report, Report::"BVX Report", 'OnRepTemp', '', false, false)]
    local procedure TakeOnRepTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('A', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVX Row", 'OnTabExt', '', false, false)]
    local procedure TakeOnTabExt(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('A', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVX Row", 'OnTabExtTemp', '', false, false)]
    local procedure TakeOnTabExtTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('A', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Page, Page::"BVX Page", 'OnPagExt', '', false, false)]
    local procedure TakeOnPagExt(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('A', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Page, Page::"BVX Page", 'OnPagExtTemp', '', false, false)]
    local procedure TakeOnPagExtTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('A', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Report, Report::"BVX Report", 'OnRepExt', '', false, false)]
    local procedure TakeOnRepExt(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('A', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Report, Report::"BVX Report", 'OnRepExtTemp', '', false, false)]
    local procedure TakeOnRepExtTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('A', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::XmlPort, Xmlport::"BVX Port", 'OnXml', '', false, false)]
    local procedure TakeOnXml(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('A', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::XmlPort, Xmlport::"BVX Port", 'OnXmlTemp', '', false, false)]
    local procedure TakeOnXmlTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('A', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Query, Query::"BVX Query", 'OnQue', '', false, false)]
    local procedure TakeOnQue(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('A', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Query, Query::"BVX Query", 'OnQueTemp', '', false, false)]
    local procedure TakeOnQueTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('A', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Page, Page::"BVX Page", 'OnPagOne', '', false, false)]
    local procedure TakeOnPagOne(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('A', Got);
    end;

    [EventSubscriber(ObjectType::Report, Report::"BVX Report", 'OnRepOne', '', false, false)]
    local procedure TakeOnRepOne(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('A', Got);
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVX Row", 'OnTabExtOne', '', false, false)]
    local procedure TakeOnTabExtOne(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('A', Got);
    end;

    [EventSubscriber(ObjectType::Page, Page::"BVX Page", 'OnPagExtOne', '', false, false)]
    local procedure TakeOnPagExtOne(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('A', Got);
    end;

    [EventSubscriber(ObjectType::Report, Report::"BVX Report", 'OnRepExtOne', '', false, false)]
    local procedure TakeOnRepExtOne(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('A', Got);
    end;

    [EventSubscriber(ObjectType::XmlPort, Xmlport::"BVX Port", 'OnXmlOne', '', false, false)]
    local procedure TakeOnXmlOne(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('A', Got);
    end;

    [EventSubscriber(ObjectType::Query, Query::"BVX Query", 'OnQueOne', '', false, false)]
    local procedure TakeOnQueOne(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('A', Got);
    end;
}

codeunit 50153 "BVX Sub B"
{
    var
        Log: Codeunit "BVX Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVX Taker", 'OnCod', '', false, false)]
    local procedure TakeOnCod(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('B', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVX Taker", 'OnCodTemp', '', false, false)]
    local procedure TakeOnCodTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('B', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVX Row", 'OnTab', '', false, false)]
    local procedure TakeOnTab(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('B', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVX Row", 'OnTabTemp', '', false, false)]
    local procedure TakeOnTabTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('B', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Page, Page::"BVX Page", 'OnPag', '', false, false)]
    local procedure TakeOnPag(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('B', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Page, Page::"BVX Page", 'OnPagTemp', '', false, false)]
    local procedure TakeOnPagTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('B', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Report, Report::"BVX Report", 'OnRep', '', false, false)]
    local procedure TakeOnRep(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('B', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Report, Report::"BVX Report", 'OnRepTemp', '', false, false)]
    local procedure TakeOnRepTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('B', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVX Row", 'OnTabExt', '', false, false)]
    local procedure TakeOnTabExt(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('B', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVX Row", 'OnTabExtTemp', '', false, false)]
    local procedure TakeOnTabExtTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('B', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Page, Page::"BVX Page", 'OnPagExt', '', false, false)]
    local procedure TakeOnPagExt(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('B', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Page, Page::"BVX Page", 'OnPagExtTemp', '', false, false)]
    local procedure TakeOnPagExtTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('B', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Report, Report::"BVX Report", 'OnRepExt', '', false, false)]
    local procedure TakeOnRepExt(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('B', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Report, Report::"BVX Report", 'OnRepExtTemp', '', false, false)]
    local procedure TakeOnRepExtTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('B', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::XmlPort, Xmlport::"BVX Port", 'OnXml', '', false, false)]
    local procedure TakeOnXml(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('B', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::XmlPort, Xmlport::"BVX Port", 'OnXmlTemp', '', false, false)]
    local procedure TakeOnXmlTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('B', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Query, Query::"BVX Query", 'OnQue', '', false, false)]
    local procedure TakeOnQue(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('B', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Query, Query::"BVX Query", 'OnQueTemp', '', false, false)]
    local procedure TakeOnQueTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('B', Got);
        Log.Change(Given);
    end;
}

codeunit 50154 "BVX Sub C"
{
    var
        Log: Codeunit "BVX Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVX Taker", 'OnCod', '', false, false)]
    local procedure TakeOnCod(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('C', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVX Taker", 'OnCodTemp', '', false, false)]
    local procedure TakeOnCodTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('C', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVX Row", 'OnTab', '', false, false)]
    local procedure TakeOnTab(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('C', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVX Row", 'OnTabTemp', '', false, false)]
    local procedure TakeOnTabTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('C', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Page, Page::"BVX Page", 'OnPag', '', false, false)]
    local procedure TakeOnPag(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('C', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Page, Page::"BVX Page", 'OnPagTemp', '', false, false)]
    local procedure TakeOnPagTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('C', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Report, Report::"BVX Report", 'OnRep', '', false, false)]
    local procedure TakeOnRep(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('C', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Report, Report::"BVX Report", 'OnRepTemp', '', false, false)]
    local procedure TakeOnRepTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('C', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVX Row", 'OnTabExt', '', false, false)]
    local procedure TakeOnTabExt(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('C', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVX Row", 'OnTabExtTemp', '', false, false)]
    local procedure TakeOnTabExtTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('C', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Page, Page::"BVX Page", 'OnPagExt', '', false, false)]
    local procedure TakeOnPagExt(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('C', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Page, Page::"BVX Page", 'OnPagExtTemp', '', false, false)]
    local procedure TakeOnPagExtTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('C', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Report, Report::"BVX Report", 'OnRepExt', '', false, false)]
    local procedure TakeOnRepExt(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('C', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Report, Report::"BVX Report", 'OnRepExtTemp', '', false, false)]
    local procedure TakeOnRepExtTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('C', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::XmlPort, Xmlport::"BVX Port", 'OnXml', '', false, false)]
    local procedure TakeOnXml(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('C', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::XmlPort, Xmlport::"BVX Port", 'OnXmlTemp', '', false, false)]
    local procedure TakeOnXmlTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('C', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Query, Query::"BVX Query", 'OnQue', '', false, false)]
    local procedure TakeOnQue(var Given: Record "BVX Row"; Got: Record "BVX Row")
    begin
        Log.Look('C', Got);
        Log.Change(Given);
    end;

    [EventSubscriber(ObjectType::Query, Query::"BVX Query", 'OnQueTemp', '', false, false)]
    local procedure TakeOnQueTemp(var Given: Record "BVX Row"; Got: Record "BVX Row" temporary)
    begin
        Log.Look('C', Got);
        Log.Change(Given);
    end;
}
