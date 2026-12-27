// Rules that are measured for a filter that code or a page set in group 2, asked for a data item that holds its
// DataItemTableView in group 2: each keeps the result of main.
enum 70981 "NFG Kind"
{
    value(0; A) { }
    value(1; B) { }
}

table 70982 "NFG Target"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Kind; Enum "NFG Kind") { }
        field(2; "Code"; Code[10]) { }
    }
    keys
    {
        key(PK; Kind, "Code") { Clustered = true; }
    }

    procedure HandsCopy(var Item: Record "NFG Gate Row"): Text
    var
        Own: Record "NFG Gate Row";
    begin
        Own.Copy(Item);
        exit(Describe(Own));
    end;

    local procedure Describe(Row: Record "NFG Gate Row"): Text
    begin
        exit(Format(Row.Count()));
    end;
}

table 70983 "NFG Gate Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
        field(4; "Kind Filter"; Enum "NFG Kind") { FieldClass = FlowFilter; }
        field(5; Target; Code[10]) { TableRelation = "NFG Target"."Code" where(Kind = field("Kind Filter")); }
        field(6; Name; Text[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "NFG Log";
    begin
        Log.Add('trigger ' + Views());
        Rec.SeesXrec();
    end;

    procedure SeesXrec()
    var
        Log: Codeunit "NFG Log";
    begin
        Log.Add('procedure ' + Views());
    end;

    procedure HandsCopy(var Item: Record "NFG Gate Row"): Text
    var
        Own: Record "NFG Gate Row";
    begin
        Own.Copy(Item);
        exit(Describe(Own));
    end;

    procedure HandsCopiedFilters(var Item: Record "NFG Gate Row"): Text
    var
        Own: Record "NFG Gate Row";
    begin
        Own.CopyFilters(Item);
        exit(Describe(Own));
    end;

    local procedure Describe(Row: Record "NFG Gate Row"): Text
    begin
        exit(Format(Row.Count()));
    end;

    local procedure Views() T: Text
    begin
        T := 'xrec [' + xRec.GetFilters() + ']';
        Rec.FilterGroup(2);
        T += ' group 2 [' + xRec.GetFilters() + ']';
        Rec.FilterGroup(0);
    end;
}

report 70984 "NFG Gate Report"
{
    UseRequestPage = false;
    ProcessingOnly = true;

    dataset
    {
        dataitem(KeyView; "NFG Gate Row")
        {
            DataItemTableView = where(Id = const(1));

            trigger OnPreDataItem()
            begin
                if Mode <> 'modify' then begin
                    HandOver(KeyView);
                    CurrReport.Break();
                end;
            end;

            trigger OnAfterGetRecord()
            begin
                ChangeRow(KeyView);
            end;
        }
        dataitem(RangeView; "NFG Gate Row")
        {
            DataItemTableView = where(Id = filter(1 .. 2));

            trigger OnPreDataItem()
            begin
                if Mode = 'deleteall' then
                    RangeView.DeleteAll();
                CurrReport.Break();
            end;
        }
        dataitem(FlowView; "NFG Gate Row")
        {
            DataItemTableView = where("Kind Filter" = const(B));

            trigger OnPreDataItem()
            begin
                if Mode = 'relation' then begin
                    FlowView.Validate(Target, 'ONLYB');
                    Log.Add('validated ' + FlowView.Target);
                end;
                CurrReport.Break();
            end;
        }
    }

    var
        Log: Codeunit "NFG Log";
        Mode: Text;

    procedure SetMode(NewMode: Text)
    begin
        Mode := NewMode;
    end;

    local procedure HandOver(var Item: Record "NFG Gate Row")
    var
        Target: Record "NFG Target";
        Other: Record "NFG Gate Row";
        Callee: Codeunit "NFG Gate Callee";
    begin
        case Mode of
            'own-table':
                Log.Add('own table ' + Other.HandsCopy(Item));
            'own-table-filters':
                Log.Add('own table ' + Other.HandsCopiedFilters(Item));
            'other-table':
                Log.Add('other table ' + Target.HandsCopy(Item));
            'reset-same':
                begin
                    Item.Reset();
                    Item.FilterGroup(2);
                    Item.SetRange(Id, 1);
                    Item.FilterGroup(0);
                    Log.Add('reset ' + Callee.Describe(Item));
                end;
            'copyfilter':
                begin
                    Item.FilterGroup(2);
                    Other.FilterGroup(2);
                    Item.CopyFilter(Id, Other.Id);
                    Item.FilterGroup(0);
                    Other.FilterGroup(0);
                    Log.Add('copied ' + Format(Other.Count()));
                    Log.Add('handed ' + Callee.Describe(Other));
                end;
        end;
    end;

    local procedure ChangeRow(var Row: Record "NFG Gate Row")
    begin
        Row.Name := 'new';
        Row.Modify(true);
    end;
}

report 70985 "NFG Hands To Request"
{
    UseRequestPage = false;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "NFG Row")
        {
            DataItemTableView = where(Status = const(Released));

            trigger OnPreDataItem()
            var
                Log: Codeunit "NFG Log";
                Second: Report "NFG Request";
            begin
                Second.SetTableView(Row);
                Log.Add(Second.RunRequestPage());
                CurrReport.Break();
            end;
        }
    }
}

codeunit 70986 "NFG Gate Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NFG Log";

    local procedure Run(Mode: Text; SetView: Boolean)
    var
        Row: Record "NFG Gate Row";
        Rep: Report "NFG Gate Report";
    begin
        if SetView then begin
            Row.SetRange(Id, 1);
            Rep.SetTableView(Row);
        end;
        Rep.SetMode(Mode);
        Rep.Run();
    end;

    local procedure Verify(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        if Actual <> Expected then
            Error('%1', Actual);
    end;

    local procedure Seed(var SetIds: List of [Guid])
    var
        Row: Record "NFG Gate Row";
        Target: Record "NFG Target";
        TempBlob: Record "NFG Blob" temporary;
        Ins: InStream;
        Out: OutStream;
        i: Integer;
    begin
        // Row by row: a DeleteAll of rows with media is a shape under test here.
        if Row.FindSet() then
            repeat
                Row.Delete();
            until Row.Next() = 0;
        Target.DeleteAll();
        TempBlob.Data.CreateOutStream(Out);
        Out.WriteText('text');
        for i := 1 to 2 do begin
            Clear(Row);
            Row.Id := i;
            Row.Name := 'old';
            TempBlob.Data.CreateInStream(Ins);
            Row.Pic.ImportStream(Ins, 'pic', 'text/plain');
            TempBlob.Data.CreateInStream(Ins);
            Row.Pics.ImportStream(Ins, 'set', 'text/plain');
            Row.Insert();
            SetIds.Add(Row.Pics.Item(1));
        end;
        Target.Kind := Target.Kind::B;
        Target."Code" := 'ONLYB';
        Target.Insert();
        Commit();
        Log.Take();
    end;

    [Test]
    procedure ModifyUnderGroup0AndView()
    var
        SetIds: List of [Guid];
    begin
        Seed(SetIds);
        Run('modify', true);
        // The filters only: BC's xRec also holds the new Name in the procedure, main's and the head's does not.
        Verify('trigger xrec [Id: 1] group 2 [Id: 1]; procedure xrec [Id: 1] group 2 [Id: 1]; ');
    end;

    [Test]
    procedure DeleteAllMediaUnderView()
    var
        Row: Record "NFG Gate Row";
        TenantMedia: Record "Tenant Media";
        SetIds: List of [Guid];
        Id: Guid;
        Kept: Integer;
    begin
        Seed(SetIds);
        Run('deleteall', false);
        foreach Id in SetIds do
            if TenantMedia.Get(Id) then
                Kept += 1;
        Log.Add('rows ' + Format(Row.Count()) + ' set items kept ' + Format(Kept));
        // Main's answer: BC keeps 1 set item.
        Verify('rows 0 set items kept 2; ');
    end;

    [RequestPageHandler]
    procedure RequestHandler(var P: TestRequestPage "NFG Request")
    begin
        // Not the value: BC shows an option filter as its number here, main and the head as its name.
        Log.Add('request filters status ' + Format(P.Row.GetFilter(Status) <> ''));
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('RequestHandler')]
    procedure RequestParametersOfHandedView()
    begin
        Log.Take();
        Report.Run(Report::"NFG Hands To Request");
        // The parameters leave out the view that the first report handed over.
        Verify('request filters status Yes; <?xml version="1.0" standalone="yes"?><ReportParameters name="NFG Request" id="70968">' +
            '<DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>; ');
    end;

    [Test]
    procedure ResetThenSameFilterByValue()
    var
        SetIds: List of [Guid];
    begin
        Seed(SetIds);
        Run('reset-same', false);
        Verify('reset 2; ');
    end;

    [Test]
    procedure CopyFilterByValue()
    var
        SetIds: List of [Guid];
    begin
        Seed(SetIds);
        Run('copyfilter', false);
        Verify('copied 1; handed 2; ');
    end;

    [Test]
    procedure OwnTableProcedureHandsCopy()
    var
        SetIds: List of [Guid];
    begin
        Seed(SetIds);
        Run('own-table', false);
        // Refused on main too: the view of the copy is not measured.
        Verify('');
    end;

    [Test]
    procedure OwnTableProcedureHandsCopiedFilters()
    var
        SetIds: List of [Guid];
    begin
        Seed(SetIds);
        Run('own-table-filters', false);
        // Refused on main too: the view of the copy is not measured.
        Verify('');
    end;

    [Test]
    procedure OtherTableProcedureHandsCopy()
    var
        SetIds: List of [Guid];
    begin
        Seed(SetIds);
        Run('other-table', false);
        // Refused on main too: the view of the copy is not measured.
        Verify('');
    end;

    [Test]
    procedure RelationUnderFlowFilterView()
    var
        SetIds: List of [Guid];
    begin
        Seed(SetIds);
        Run('relation', false);
        // Refused on main too: the text after the Validate is not measured.
        Verify('');
    end;
}

codeunit 70987 "NFG Gate Callee"
{
    procedure Describe(Row: Record "NFG Gate Row"): Text
    begin
        exit(Format(Row.Count()));
    end;
}
