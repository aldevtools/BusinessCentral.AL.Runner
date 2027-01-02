table 50100 "BVR Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
        field(3; Status; Option) { OptionMembers = Open,Posted; }
        field(4; Amount; Decimal) { }
        field(5; Doc; Code[10]) { }
        field(6; Total; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("BVR Line".Amount where("Row Id" = field(Id)));
        }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByStatusName; Status, Name) { }
    }

    procedure HandRec(Use: Text; var Reading: Text)
    var
        Callee: Codeunit "BVR Callee";
    begin
        Callee.Take(Rec, Use, Reading);
    end;

    procedure HandRecToOwnLocal(Use: Text; var Reading: Text)
    begin
        OwnTake(Rec, Use, Reading);
    end;

    procedure LocalToOwnTable(Level: Text; Loaded: Boolean; var Reading: Text)
    var
        Row: Record "BVR Row";
        Tools: Codeunit "BVR Tools";
    begin
        if Loaded then
            Tools.LoadedLoop(Row, Level)
        else
            Tools.Prepare(Row, Level);
        Reading := 'before ' + Tools.State(Row) + ' | ';
        OwnTake(Row, Tools.UseFor(Loaded), Reading);
        Reading += ' | after ' + Tools.State(Row);
    end;

    procedure LocalToCodeunit(Level: Text; Loaded: Boolean; var Reading: Text)
    var
        Row: Record "BVR Row";
        Tools: Codeunit "BVR Tools";
        Callee: Codeunit "BVR Callee";
    begin
        if Loaded then
            Tools.LoadedLoop(Row, Level)
        else
            Tools.Prepare(Row, Level);
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, Tools.UseFor(Loaded), Reading);
        Reading += ' | after ' + Tools.State(Row);
    end;

    local procedure OwnTake(Row: Record "BVR Row"; Use: Text; var Reading: Text)
    var
        Tools: Codeunit "BVR Tools";
    begin
        Tools.UseCopy(Row, Use, Reading);
    end;

    procedure XRecToOwn(Use: Text; var Reading: Text)
    var
        Tools: Codeunit "BVR Tools";
    begin
        Reading += 'xrec ' + Tools.State(xRec) + ' | ';
        TakeInTable(xRec, Use, Reading);
    end;

    procedure TakeInTable(Row: Record "BVR Row"; Use: Text; var Reading: Text)
    var
        Tools: Codeunit "BVR Tools";
    begin
        Tools.UseCopy(Row, Use, Reading);
    end;
}

table 50101 "BVR Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Row Id"; Integer) { }
        field(2; "Line No."; Integer) { }
        field(3; Amount; Decimal) { }
    }

    keys
    {
        key(PK; "Row Id", "Line No.") { Clustered = true; }
    }
}

tableextension 50103 "BVR Row Ext" extends "BVR Row"
{
    procedure HandRecExt(Use: Text; var Reading: Text)
    var
        Callee: Codeunit "BVR Callee";
    begin
        Callee.Take(Rec, Use, Reading);
    end;

    procedure TakeInExt(Row: Record "BVR Row"; Use: Text; var Reading: Text)
    var
        Tools: Codeunit "BVR Tools";
    begin
        Tools.UseCopy(Row, Use, Reading);
    end;
}

page 50104 "BVR Page"
{
    PageType = List;
    SourceTable = "BVR Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    procedure HandLocal(Level: Text; var Reading: Text)
    var
        Row: Record "BVR Row";
        Callee: Codeunit "BVR Callee";
        Tools: Codeunit "BVR Tools";
    begin
        Tools.Prepare(Row, Level);
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
    end;

    procedure HandRec(Level: Text; var Reading: Text)
    var
        Callee: Codeunit "BVR Callee";
        Tools: Codeunit "BVR Tools";
    begin
        Tools.Prepare(Rec, Level);
        Reading := 'before ' + Tools.State(Rec) + ' | ';
        Callee.Take(Rec, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Rec);
    end;

    procedure Take(Row: Record "BVR Row"; Use: Text; var Reading: Text)
    var
        Tools: Codeunit "BVR Tools";
    begin
        Tools.UseCopy(Row, Use, Reading);
    end;
}

report 50105 "BVR Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Item; "BVR Row")
        {
            DataItemTableView = sorting(Status, Name) where(Status = const(Posted));

            trigger OnPreDataItem()
            var
                Log: Codeunit "BVR Log";
            begin
                if Log.GetLoaded() then
                    Item.SetLoadFields(Doc);
                if Log.GetLevel() = 'UpdLock' then
                    Item.ReadIsolation(IsolationLevel::UpdLock);
                Item.SetRange(Name, 'C', 'D');
            end;

            trigger OnAfterGetRecord()
            var
                Callee: Codeunit "BVR Callee";
                Tools: Codeunit "BVR Tools";
                Log: Codeunit "BVR Log";
                Reading: Text;
                OtherInstance: Report "BVR Report";
            begin
                Reading := 'before ' + Tools.State(Item) + ' | ';
                if Log.GetOther() then
                    OtherInstance.Take(Item, Log.GetUse(), Reading)
                else if Log.GetOwn() then
                    Take(Item, Log.GetUse(), Reading)
                else
                    Callee.Take(Item, Log.GetUse(), Reading);
                Reading += ' | after ' + Tools.State(Item) + ' ## ';
                Log.Add(Reading);
            end;
        }
    }

    procedure HandLocal(Level: Text; var Reading: Text)
    var
        Row: Record "BVR Row";
        Callee: Codeunit "BVR Callee";
        Tools: Codeunit "BVR Tools";
    begin
        Tools.Prepare(Row, Level);
        Reading := 'before ' + Tools.State(Row) + ' | ';
        Callee.Take(Row, 'CalcFields', Reading);
        Reading += ' | after ' + Tools.State(Row);
    end;

    procedure Take(Row: Record "BVR Row"; Use: Text; var Reading: Text)
    var
        Tools: Codeunit "BVR Tools";
    begin
        Tools.UseCopy(Row, Use, Reading);
    end;
}

// Two data items: the nested one is handed by value.
report 50113 "BVR Nested Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Head; "BVR Row")
        {
            DataItemTableView = sorting(Id) where(Id = const(1));

            dataitem(Item; "BVR Row")
            {
                DataItemTableView = sorting(Status, Name) where(Status = const(Posted));

                trigger OnPreDataItem()
                var
                    Log: Codeunit "BVR Log";
                begin
                    if Log.GetLoaded() then
                        Item.SetLoadFields(Doc);
                    if Log.GetLevel() = 'UpdLock' then
                        Item.ReadIsolation(IsolationLevel::UpdLock);
                    Item.SetRange(Name, 'C', 'D');
                end;

                trigger OnAfterGetRecord()
                var
                    Callee: Codeunit "BVR Callee";
                    Tools: Codeunit "BVR Tools";
                    Log: Codeunit "BVR Log";
                    Reading: Text;
                begin
                    Reading := 'before ' + Tools.State(Item) + ' | ';
                    if Log.GetOwn() then
                        Take(Item, Log.GetUse(), Reading)
                    else
                        Callee.Take(Item, Log.GetUse(), Reading);
                    Reading += ' | after ' + Tools.State(Item) + ' ## ';
                    Log.Add(Reading);
                end;
            }
        }
    }

    local procedure Take(Row: Record "BVR Row"; Use: Text; var Reading: Text)
    var
        Tools: Codeunit "BVR Tools";
    begin
        Tools.UseCopy(Row, Use, Reading);
    end;
}

interface "BVR Taker"
{
    procedure Take(Row: Record "BVR Row"; Use: Text; var Reading: Text);
}

codeunit 50106 "BVR Impl" implements "BVR Taker"
{
    procedure Take(Row: Record "BVR Row"; Use: Text; var Reading: Text)
    var
        Tools: Codeunit "BVR Tools";
    begin
        Tools.UseCopy(Row, Use, Reading);
    end;
}

codeunit 50107 "BVR Callee"
{
    procedure Take(Row: Record "BVR Row"; Use: Text; var Reading: Text)
    var
        Tools: Codeunit "BVR Tools";
    begin
        Tools.UseCopy(Row, Use, Reading);
    end;

    procedure TakeTemp(Row: Record "BVR Row" temporary; Use: Text; var Reading: Text)
    var
        Tools: Codeunit "BVR Tools";
    begin
        Tools.UseCopy(Row, Use, Reading);
    end;

    procedure TakeVariant(Value: Variant; var Reading: Text)
    var
        Ref: RecordRef;
        Tools: Codeunit "BVR Tools";
    begin
        Ref.GetTable(Value);
        Reading += 'copy ' + Tools.RefState(Ref);
    end;

    procedure TakeVariantAssign(Value: Variant; var Reading: Text)
    var
        Row: Record "BVR Row";
        Tools: Codeunit "BVR Tools";
    begin
        Row := Value;
        Reading += 'assigned ' + Tools.State(Row) + ' n=' + Format(Row.Count());
    end;

    procedure TakeVariantOn(Value: Variant; var Reading: Text)
    begin
        Take(Value, 'CalcFields', Reading);
    end;
}

codeunit 50108 "BVR Tools"
{
    procedure LoadedLoop(var Row: Record "BVR Row"; Level: Text)
    begin
        Row.SetCurrentKey(Status, Name);
        Row.SetRange(Status, Row.Status::Posted);
        Row.SetRange(Name, 'A', 'D');
        Row.SetLoadFields(Doc);
        SetLevel(Row, Level);
        if Row.FindSet() then
            repeat
            until Row.Next() = 0;
    end;

    procedure Prepare(var Row: Record "BVR Row"; Level: Text)
    begin
        Row.SetRange(Status, Row.Status::Posted);
        Row.SetRange(Name, 'A', 'D');
        SetLevel(Row, Level);
        Row.FindFirst();
    end;

    // One, three or five filters, each on a Normal field and each met by the rows 2, 3 and 5.
    procedure Narrow(var Row: Record "BVR Row"; Count: Integer)
    begin
        Row.SetRange(Status, Row.Status::Posted);
        if Count >= 3 then begin
            Row.SetRange(Name, 'A', 'D');
            Row.SetRange(Id, 1, 5);
        end;
        if Count = 5 then begin
            Row.SetRange(Amount, 0, 100);
            Row.SetRange(Doc, 'D1', 'D5');
        end;
    end;

    procedure PrepareCount(var Row: Record "BVR Row"; Count: Integer; Level: Text)
    begin
        Narrow(Row, Count);
        SetLevel(Row, Level);
        Row.FindFirst();
    end;

    procedure LoadedCount(var Row: Record "BVR Row"; Count: Integer; Level: Text)
    begin
        Row.SetCurrentKey(Status, Name);
        Narrow(Row, Count);
        Row.SetLoadFields(Doc);
        SetLevel(Row, Level);
        if Row.FindSet() then
            repeat
            until Row.Next() = 0;
    end;

    procedure SetLevel(var Row: Record "BVR Row"; Level: Text)
    begin
        if Level = 'UpdLock' then
            Row.ReadIsolation(IsolationLevel::UpdLock);
    end;

    procedure UseFor(Loaded: Boolean): Text
    begin
        if Loaded then
            exit('Key');
        exit('CalcFields');
    end;

    procedure UseCopy(var Row: Record "BVR Row"; Use: Text; var Reading: Text)
    begin
        case Use of
            'Key':
                Row.SetCurrentKey(Status, Name);
            'CalcFields':
                Row.CalcFields(Total);
        end;
        // The loaded state is read before the first field read of the copy.
        Reading += 'copy ' + State(Row);
        Reading += ' id=' + Format(Row.Id) + ' total now=' + Format(Row.Total) + ' n=' + Format(Row.Count());
        if Row.FindFirst() then
            Reading += ' first=' + Format(Row.Id) + ' amount=' + Format(Row.Amount) + ' total found=' + Format(Row.Total);
    end;

    // No field is read here: the loaded state is what the platform holds before any field read.
    procedure State(var Row: Record "BVR Row"): Text
    begin
        exit('iso=' + Format(Row.ReadIsolation()) + ' f={' + Row.GetFilters() + '} grp=' + Format(Row.FilterGroup())
            + ' key=' + Row.CurrentKey() + ' asc=' + Format(Row.Ascending()) + ' doc loaded=' + Format(Row.AreFieldsLoaded(Row.Doc))
            + ' amount loaded=' + Format(Row.AreFieldsLoaded(Row.Amount)));
    end;

    procedure RefState(var Ref: RecordRef): Text
    var
        Found: Text;
    begin
        Found := 'iso=' + Format(Ref.ReadIsolation()) + ' f={' + Ref.GetFilters() + '} grp=' + Format(Ref.FilterGroup())
            + ' key=' + Ref.CurrentKey() + ' doc loaded=' + Format(Ref.AreFieldsLoaded(5))
            + ' amount loaded=' + Format(Ref.AreFieldsLoaded(4)) + ' n=' + Format(Ref.Count());
        exit(Found);
    end;
}

codeunit 50109 "BVR Log"
{
    SingleInstance = true;

    var
        Text: Text;
        Use: Text;
        Level: Text;
        Loaded: Boolean;
        Own: Boolean;
        Other: Boolean;

    procedure SetOther()
    begin
        Other := true;
    end;

    procedure GetOther(): Boolean
    begin
        exit(Other);
    end;

    procedure SetOwn()
    begin
        Own := true;
    end;

    procedure GetOwn(): Boolean
    begin
        exit(Own);
    end;

    procedure Start(NewUse: Text; NewLevel: Text; NewLoaded: Boolean)
    begin
        Text := '';
        Use := NewUse;
        Level := NewLevel;
        Loaded := NewLoaded;
        Own := false;
        Other := false;
    end;

    procedure Add(More: Text)
    begin
        Text += More;
    end;

    procedure Get(): Text
    begin
        exit(Text);
    end;

    procedure GetUse(): Text
    begin
        exit(Use);
    end;

    procedure GetLevel(): Text
    begin
        exit(Level);
    end;

    procedure GetLoaded(): Boolean
    begin
        exit(Loaded);
    end;
}

codeunit 50112 "BVR Trigger Caller"
{
    trigger OnRun()
    var
        Row: Record "BVR Row";
        Tools: Codeunit "BVR Tools";
        Log: Codeunit "BVR Log";
        CalleePage: Page "BVR Page";
        Reading: Text;
    begin
        Tools.Prepare(Row, '');
        Reading := 'before ' + Tools.State(Row) + ' | ';
        CalleePage.Take(Row, 'CalcFields', Reading);
        Log.Start('', '', false);
        Log.Add(Reading + ' | after ' + Tools.State(Row));
    end;
}
