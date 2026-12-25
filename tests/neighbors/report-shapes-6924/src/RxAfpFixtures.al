// A dataset column whose AutoFormatExpression calls a procedure: when Business Central calls it. The procedures log each call
// and insert one row, so a test reads the order and the writes.
table 80410 "RX AFP Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amt; Decimal) { }
        field(3; FieldAmt; Decimal) { AutoFormatType = 1; }
        field(4; Txt; Text[50]) { }
        field(5; Nothing; Decimal) { }
        field(6; Big; BigInteger) { }
        field(7; Dur; Duration) { }
        field(8; Day; Date) { }
        field(9; Flag; Boolean) { }
        field(10; Choice; Option) { OptionMembers = Zero,One; }
        field(11; Kind; Enum "RX AFP Kind") { }
    }
    keys { key(PK; Id) { Clustered = true; } }

    procedure Currency(C: Text): Text
    var
        Log: Codeunit "RX AFP Log";
    begin
        Log.AddCall(C);
        exit('EUR');
    end;

    procedure Bare(): Text
    begin
        exit(Currency('Bare'));
    end;
}

enum 80410 "RX AFP Kind"
{
    Extensible = false;
    value(0; Zero) { }
    value(1; One) { }
}

interface "RX AFP Currency"
{
    procedure Currency(C: Text): Text;
}

table 80411 "RX AFP Kid"
{
    fields
    {
        field(1; Ref; Integer) { }
        field(2; Id; Integer) { }
    }
    keys { key(PK; Ref, Id) { Clustered = true; } }
}

table 80412 "RX AFP Call"
{
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; Tag; Text[50]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 80411 "RX AFP Log"
{
    SingleInstance = true;

    var
        All: TextBuilder;
        FailAt: Text;
        CommitAt: Text;

    procedure Reset(NewFailAt: Text; NewCommitAt: Text)
    begin
        All.Clear();
        FailAt := NewFailAt;
        CommitAt := NewCommitAt;
    end;

    procedure Add(T: Text)
    begin
        All.Append(T + ';');
    end;

    procedure AddCall(Tag: Text)
    var
        Call: Record "RX AFP Call";
    begin
        Add('fmt' + Tag);
        Call.Tag := CopyStr(Tag, 1, MaxStrLen(Call.Tag));
        Call.Insert();
        if Tag = CommitAt then
            Commit();
        if Tag = FailAt then
            Error('FMT ERR ' + Tag);
    end;

    procedure Get(): Text
    begin
        exit(All.ToText());
    end;
}

codeunit 80412 "RX AFP Helper" implements "RX AFP Currency"
{
    procedure Currency(C: Text): Text
    var
        Log: Codeunit "RX AFP Log";
    begin
        Log.AddCall(C);
        exit('EUR');
    end;
}

report 80410 "RX AFP Kinds"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RXAfpKinds.docx';

    dataset
    {
        dataitem(Head; "RX AFP Row")
        {
            column(NoType; Head.Amt) { AutoFormatExpression = Fmt('NoType', 'EUR'); }
            column(Type0; Head.Amt) { AutoFormatType = 0; AutoFormatExpression = Fmt('Type0', 'EUR'); }
            column(Type1; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Fmt('Type1', 'EUR'); }
            column(Type2; Head.Amt) { AutoFormatType = 2; AutoFormatExpression = Fmt('Type2', 'EUR'); }
            column(Type4; Head.Amt) { AutoFormatType = 4; AutoFormatExpression = Fmt('Type4', 'EUR'); }
            column(Type5; Head.Amt) { AutoFormatType = 5; AutoFormatExpression = Fmt('Type5', 'EUR'); }
            column(Type10; Head.Amt) { AutoFormatType = 10; AutoFormatExpression = Fmt('Type10', '1,EUR'); }
            column(Type11; Head.Amt) { AutoFormatType = 11; AutoFormatExpression = Fmt('Type11', '<Precision,3:3><Standard Format,0>'); }
            column(FieldType; Head.FieldAmt) { AutoFormatExpression = Fmt('FieldType', 'EUR'); }
            column(Whole; Head.Id) { AutoFormatType = 1; AutoFormatExpression = Fmt('Whole', 'EUR'); }
            column(Words; Head.Txt) { AutoFormatType = 1; AutoFormatExpression = Fmt('Words', 'EUR'); }
            column(Zero; Head.Nothing) { AutoFormatType = 1; AutoFormatExpression = Fmt('Zero', 'EUR'); }
            column(TableProc; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Head.Currency('TableProc'); }
            column(NoBrackets; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Head.Bare; }
            column(UnitProc; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Helper.Currency('UnitProc'); }
            column(Inside; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = CopyStr(Fmt('Inside', 'EUR'), 1, 10); }

            trigger OnAfterGetRecord()
            begin
                Log.Add('rec' + Format(Head.Id));
            end;
        }
    }

    var
        Log: Codeunit "RX AFP Log";
        Helper: Codeunit "RX AFP Helper";

    local procedure Src(C: Text): Decimal
    begin
        Log.Add('src' + C);
        exit(Head.Amt);
    end;

    local procedure Fmt(C: Text; Result: Text): Text
    begin
        Log.AddCall(C);
        exit(Result);
    end;
}

report 80411 "RX AFP Order"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RXAfpOrder.docx';

    dataset
    {
        dataitem(Head; "RX AFP Row")
        {
            column(ColA; Src('A')) { AutoFormatType = 1; AutoFormatExpression = Fmt('A', 'EUR'); }
            column(ColB; Src('B')) { AutoFormatType = 2; AutoFormatExpression = Fmt('B', 'EUR'); }
            dataitem(Kid; "RX AFP Kid")
            {
                DataItemLink = Ref = field(Id);
                column(KidAmt; Src('K')) { AutoFormatType = 1; AutoFormatExpression = Fmt('K', 'EUR'); }
            }

            trigger OnAfterGetRecord()
            begin
                Log.Add('rec' + Format(Head.Id));
            end;
        }
    }

    var
        Log: Codeunit "RX AFP Log";
        Helper: Codeunit "RX AFP Helper";

    local procedure Src(C: Text): Decimal
    begin
        Log.Add('src' + C);
        exit(Head.Amt);
    end;

    local procedure Fmt(C: Text; Result: Text): Text
    begin
        Log.AddCall(C);
        exit(Result);
    end;
}

report 80412 "RX AFP Other Types"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RXAfpKinds.docx';

    dataset
    {
        dataitem(Head; "RX AFP Row")
        {
            column(Type3; Head.Amt) { AutoFormatType = 3; AutoFormatExpression = Fmt('Type3', 'EUR'); }
            column(Type6; Head.Amt) { AutoFormatType = 6; AutoFormatExpression = Fmt('Type6', 'EUR'); }
            column(Type7; Head.Amt) { AutoFormatType = 7; AutoFormatExpression = Fmt('Type7', 'EUR'); }
            column(Type8; Head.Amt) { AutoFormatType = 8; AutoFormatExpression = Fmt('Type8', 'EUR'); }
            column(Type9; Head.Amt) { AutoFormatType = 9; AutoFormatExpression = Fmt('Type9', 'EUR'); }
            column(Type12; Head.Amt) { AutoFormatType = 12; AutoFormatExpression = Fmt('Type12', 'EUR'); }
            column(Type99; Head.Amt) { AutoFormatType = 99; AutoFormatExpression = Fmt('Type99', 'EUR'); }
            column(Type50000; Head.Amt) { AutoFormatType = 50000; AutoFormatExpression = Fmt('Type50000', 'EUR'); }

            trigger OnAfterGetRecord()
            begin
                Log.Add('rec' + Format(Head.Id));
            end;
        }
    }

    var
        Log: Codeunit "RX AFP Log";

    local procedure Fmt(C: Text; Result: Text): Text
    begin
        Log.AddCall(C);
        exit(Result);
    end;
}

report 80413 "RX AFP Values"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RXAfpKinds.docx';

    dataset
    {
        dataitem(Head; "RX AFP Row")
        {
            column(Whole; Head.Id) { AutoFormatType = 1; AutoFormatExpression = Fmt('Whole', 'EUR'); }
            column(Big; Head.Big) { AutoFormatType = 1; AutoFormatExpression = Fmt('Big', 'EUR'); }
            column(Dur; Head.Dur) { AutoFormatType = 1; AutoFormatExpression = Fmt('Dur', 'EUR'); }
            column(Day; Head.Day) { AutoFormatType = 1; AutoFormatExpression = Fmt('Day', 'EUR'); }
            column(Flag; Head.Flag) { AutoFormatType = 1; AutoFormatExpression = Fmt('Flag', 'EUR'); }
            column(Choice; Head.Choice) { AutoFormatType = 1; AutoFormatExpression = Fmt('Choice', 'EUR'); }
            column(Kind; Head.Kind) { AutoFormatType = 1; AutoFormatExpression = Fmt('Kind', 'EUR'); }
            column(Words; Head.Txt) { AutoFormatType = 1; AutoFormatExpression = Fmt('Words', 'EUR'); }
            column(Quotient; Head.Id / 1) { AutoFormatType = 1; AutoFormatExpression = Fmt('Quotient', 'EUR'); }
            column(Product; Head.Id * 2) { AutoFormatType = 1; AutoFormatExpression = Fmt('Product', 'EUR'); }
            column(Sum; Head.Id + Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Fmt('Sum', 'EUR'); }
            column(DecVar; DecValue) { AutoFormatType = 1; AutoFormatExpression = Fmt('DecVar', 'EUR'); }
            column(PickInt; Yes ? 1 : 2.5) { AutoFormatType = 1; AutoFormatExpression = Fmt('PickInt', 'EUR'); }
            column(PickDec; Yes ? 2.5 : 1) { AutoFormatType = 1; AutoFormatExpression = Fmt('PickDec', 'EUR'); }
            column(Whole10; Head.Id) { AutoFormatType = 10; AutoFormatExpression = Fmt('Whole10', '1,EUR'); }
            column(Big10; Head.Big) { AutoFormatType = 10; AutoFormatExpression = Fmt('Big10', '1,EUR'); }
            column(Dur10; Head.Dur) { AutoFormatType = 10; AutoFormatExpression = Fmt('Dur10', '1,EUR'); }
            column(Day10; Head.Day) { AutoFormatType = 10; AutoFormatExpression = Fmt('Day10', '1,EUR'); }
            column(Flag10; Head.Flag) { AutoFormatType = 10; AutoFormatExpression = Fmt('Flag10', '1,EUR'); }
            column(Choice10; Head.Choice) { AutoFormatType = 10; AutoFormatExpression = Fmt('Choice10', '1,EUR'); }
            column(Kind10; Head.Kind) { AutoFormatType = 10; AutoFormatExpression = Fmt('Kind10', '1,EUR'); }
            column(Words10; Head.Txt) { AutoFormatType = 10; AutoFormatExpression = Fmt('Words10', '1,EUR'); }
            column(Amt10; Head.Amt) { AutoFormatType = 10; AutoFormatExpression = Fmt('Amt10', '1,EUR'); }
            column(Whole11; Head.Id) { AutoFormatType = 11; AutoFormatExpression = Fmt('Whole11', '<Precision,3:3><Standard Format,0>'); }
            column(Big11; Head.Big) { AutoFormatType = 11; AutoFormatExpression = Fmt('Big11', '<Precision,3:3><Standard Format,0>'); }
            column(Dur11; Head.Dur) { AutoFormatType = 11; AutoFormatExpression = Fmt('Dur11', '<Precision,3:3><Standard Format,0>'); }
            column(Day11; Head.Day) { AutoFormatType = 11; AutoFormatExpression = Fmt('Day11', '<Precision,3:3><Standard Format,0>'); }
            column(Flag11; Head.Flag) { AutoFormatType = 11; AutoFormatExpression = Fmt('Flag11', '<Precision,3:3><Standard Format,0>'); }
            column(Choice11; Head.Choice) { AutoFormatType = 11; AutoFormatExpression = Fmt('Choice11', '<Precision,3:3><Standard Format,0>'); }
            column(Kind11; Head.Kind) { AutoFormatType = 11; AutoFormatExpression = Fmt('Kind11', '<Precision,3:3><Standard Format,0>'); }
            column(Words11; Head.Txt) { AutoFormatType = 11; AutoFormatExpression = Fmt('Words11', '<Precision,3:3><Standard Format,0>'); }
            column(Amt11; Head.Amt) { AutoFormatType = 11; AutoFormatExpression = Fmt('Amt11', '<Precision,3:3><Standard Format,0>'); }

            trigger OnAfterGetRecord()
            begin
                Log.Add('rec' + Format(Head.Id));
                DecValue := 5.25;
                Yes := true;
            end;
        }
    }

    var
        Log: Codeunit "RX AFP Log";
        DecValue: Decimal;
        Yes: Boolean;

    local procedure Fmt(C: Text; Result: Text): Text
    begin
        Log.AddCall(C);
        exit(Result);
    end;
}

codeunit 80413 "RX AFP Runner"
{
    trigger OnRun()
    var
        Log: Codeunit "RX AFP Log";
    begin
        Log.AddCall('RunUnit');
    end;
}

page 80410 "RX AFP Page"
{
    procedure Currency(C: Text): Text
    var
        Helper: Codeunit "RX AFP Helper";
    begin
        exit(Helper.Currency(C));
    end;
}

query 80410 "RX AFP Query"
{
    elements
    {
        dataitem(Head; "RX AFP Row")
        {
            column(Id; Id) { }
        }
    }

    procedure Currency(C: Text): Text
    var
        Helper: Codeunit "RX AFP Helper";
    begin
        exit(Helper.Currency(C));
    end;
}

report 80414 "RX AFP Receivers"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RXAfpKinds.docx';

    dataset
    {
        dataitem(Head; "RX AFP Row")
        {
            // First: a Codeunit.Run whose result is used raises an error once an earlier column has written a row.
            column(RunUnit; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Format(Codeunit.Run(Codeunit::"RX AFP Runner")); }
            column(ThisProc; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = this.Fmt('This', 'EUR'); }
            column(GlobalRec; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Other.Currency('GlobalRec'); }
            column(TempRec; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = TempOther.Currency('TempRec'); }
            column(ArrayRec; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Others[2].Currency('ArrayRec'); }
            column(ArrayUnit; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Helpers[2].Currency('ArrayUnit'); }
            column(Iface; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Formatter.Currency('Iface'); }
            column(IfaceList; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Formatters.Get(1).Currency('IfaceList'); }
            column(PageProc; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = PageVar.Currency('PageProc'); }
            column(QueryProc; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = QueryVar.Currency('QueryProc'); }
            column(ReportProc; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = ReportVar.Currency('ReportProc'); }
            column(TwoCalls; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Fmt('Two1', '') + Fmt('Two2', 'EUR'); }
            column(Nested; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Fmt('Nested' + Fmt('Inner', ''), 'EUR'); }
            column(Pick; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Yes ? Fmt('PickYes', 'EUR') : Fmt('PickNo', 'EUR'); }

            trigger OnAfterGetRecord()
            begin
                Log.Add('rec' + Format(Head.Id));
            end;
        }
    }

    trigger OnPreReport()
    var
        Helper: Codeunit "RX AFP Helper";
    begin
        Formatter := Helper;
        Formatters.Add(Helper);
        Yes := true;
    end;

    var
        Log: Codeunit "RX AFP Log";
        Other: Record "RX AFP Row";
        TempOther: Record "RX AFP Row" temporary;
        Others: array[2] of Record "RX AFP Row";
        Helpers: array[2] of Codeunit "RX AFP Helper";
        Formatter: Interface "RX AFP Currency";
        Formatters: List of [Interface "RX AFP Currency"];
        PageVar: Page "RX AFP Page";
        QueryVar: Query "RX AFP Query";
        ReportVar: Report "RX AFP Base";
        Yes: Boolean;

    local procedure Fmt(C: Text; Result: Text): Text
    begin
        Log.AddCall(C);
        exit(Result);
    end;
}

report 80415 "RX AFP Base"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RXAfpKinds.docx';

    dataset
    {
        dataitem(Head; "RX AFP Row")
        {
            column(BaseAmt; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Currency('Base'); }

            trigger OnAfterGetRecord()
            begin
                Log.Add('rec' + Format(Head.Id));
            end;
        }
    }

    var
        Log: Codeunit "RX AFP Log";
        Helper: Codeunit "RX AFP Helper";

    procedure Currency(C: Text): Text
    begin
        exit(Helper.Currency(C));
    end;
}

reportextension 80410 "RX AFP Base Ext" extends "RX AFP Base"
{
    dataset
    {
        add(Head)
        {
            column(ExtOwn; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = ExtCurrency('ExtOwn'); }
            column(ExtItem; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Head.Currency('ExtItem'); }
            column(ExtBase; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Currency('ExtBase'); }
            column(ExtUnit; Head.Amt) { AutoFormatType = 10; AutoFormatExpression = ExtHelper.Currency('ExtUnit'); }
            column(ExtNoType; Head.Amt) { AutoFormatExpression = Head.Currency('ExtNoType'); }
        }
    }

    var
        ExtHelper: Codeunit "RX AFP Helper";

    local procedure ExtCurrency(C: Text): Text
    begin
        exit(ExtHelper.Currency(C));
    end;
}

report 80416 "RX AFP Fields"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RXAfpKinds.docx';

    dataset
    {
        dataitem(Head; "RX AFP Row")
        {
            column(First; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Fmt('First', 'EUR'); }
            column(Second; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Fmt('Second', 'EUR'); }

            trigger OnAfterGetRecord()
            begin
                Log.Add('rec' + Format(Head.Id));
            end;
        }
    }

    var
        Log: Codeunit "RX AFP Log";

    local procedure Fmt(C: Text; Result: Text): Text
    begin
        Log.AddCall(C);
        exit(Result);
    end;
}

report 80417 "RX AFP No Procedure"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RXAfpKinds.docx';

    dataset
    {
        dataitem(Head; "RX AFP Row")
        {
            column(Whole; Head.Id) { AutoFormatType = 1; AutoFormatExpression = Codes[Zero]; }
            column(Amount; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Codes[Zero]; }

            trigger OnAfterGetRecord()
            begin
                Log.Add('rec' + Format(Head.Id));
            end;
        }
    }

    var
        Log: Codeunit "RX AFP Log";
        Codes: array[2] of Text;
        Zero: Integer;
}

report 80418 "RX AFP Long"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RXAfpKinds.docx';

    dataset
    {
        dataitem(Head; "RX AFP Row")
        {
            column(Whole; Head.Id) { AutoFormatType = 1; AutoFormatExpression = Fmt('Whole', PadStr('E', 100, 'E')); }
            column(Amount; Head.Amt) { AutoFormatType = 1; AutoFormatExpression = Fmt('Amount', PadStr('E', 100, 'E')); }

            trigger OnAfterGetRecord()
            begin
                Log.Add('rec' + Format(Head.Id));
            end;
        }
    }

    var
        Log: Codeunit "RX AFP Log";

    local procedure Fmt(C: Text; Result: Text): Text
    begin
        Log.AddCall(C);
        exit(Result);
    end;
}
