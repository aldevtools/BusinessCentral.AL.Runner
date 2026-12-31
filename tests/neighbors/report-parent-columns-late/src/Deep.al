// Column errors of nested data items and of sources that call no procedure of their own (`1 + Fn()`,
// `Row.Method()`). Shape: 1 the grandchild spoils, 2 the grandchild's OnPreDataItem spoils and has no
// row, 3 the child spoils and the grandchild repairs, 4 the child spoils.
codeunit 61020 "NB Deep State"
{
    SingleInstance = true;

    var
        CurrentKind: Integer;
        CurrentShape: Integer;
        Bad: Boolean;

    procedure Start(NewKind: Integer; NewShape: Integer)
    begin
        CurrentKind := NewKind;
        CurrentShape := NewShape;
        Bad := false;
    end;

    procedure Kind(): Integer
    begin
        exit(CurrentKind);
    end;

    procedure Shape(): Integer
    begin
        exit(CurrentShape);
    end;

    procedure SetBad(NewBad: Boolean)
    begin
        Bad := NewBad;
    end;

    procedure IsBad(): Boolean
    begin
        exit(Bad);
    end;
}

table 61020 "NB Deep Row"
{
    fields
    {
        field(1; PK; Code[10]) { }
        field(2; N; Integer) { }
    }
    keys { key(PK; PK) { Clustered = true; } }

    procedure Method(): Integer
    var
        State: Codeunit "NB Deep State";
        Raiser: Codeunit "NB Deep Raise";
    begin
        if State.IsBad() then
            Raiser.Raise(State.Kind());
        exit(2);
    end;
}

codeunit 61021 "NB Deep Raise"
{
    // 1 Error, 2 TestField, 3 FieldError, 4 Get of a missing row, 5 Modify of a stale row
    procedure Raise(Kind: Integer)
    var
        A: Record "NB Deep Row";
        B: Record "NB Deep Row";
    begin
        case Kind of
            1, 7:
                Error('boom %1', 7);
            2:
                begin
                    A.Get('A');
                    A.TestField(N, 99);
                end;
            3:
                begin
                    A.Get('A');
                    A.FieldError(N);
                end;
            4:
                A.Get('NONE');
            5:
                begin
                    A.Get('A');
                    B.Get('A');
                    A.N += 1;
                    A.Modify();
                    B.N += 2;
                    B.Modify();
                end;
        end;
    end;
}

// Kind of "NB Deep" and "NB Deep Leaf": 1 div, 2 array index, 3 List.Get, 4 a function column that
// raises Error, 7 Row.Method() raising Error, 6 the parent column
report 61020 "NB Deep"
{
    UsageCategory = None;

    dataset
    {
        dataitem(P; "Integer")
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            // Set here, so the read right after this trigger succeeds.
            column(cTop; 10 div VTop) { }

            dataitem(C; "NB Deep Row")
            {
                DataItemTableView = sorting(PK) where(PK = const('A'));
                column(cDiv; 10 div VDiv) { }
                column(cArr; GArr[VIdx]) { }
                column(cList; GList.Get(VList)) { }
                column(cFn; Fn()) { }
                column(cMeth; C.Method()) { }

                dataitem(G; "Integer")
                {
                    DataItemTableView = sorting(Number) where(Number = const(1));
                    column(cG; Number) { }

                    trigger OnPreDataItem()
                    begin
                        if State.Shape() = 2 then begin
                            Spoil();
                            SetRange(Number, 9);
                        end;
                    end;

                    trigger OnAfterGetRecord()
                    begin
                        if State.Shape() = 1 then
                            Spoil();
                        if State.Shape() = 3 then
                            Valid();
                    end;
                }

                trigger OnAfterGetRecord()
                begin
                    Valid();
                    if State.Shape() in [3, 4] then
                        Spoil();
                end;
            }

            trigger OnAfterGetRecord()
            begin
                VTop := 1;
            end;
        }
    }

    var
        State: Codeunit "NB Deep State";
        GList: List of [Text];
        GArr: array[3] of Text;
        VTop, VDiv, VIdx, VList, VFn : Integer;

    local procedure Valid()
    begin
        VTop := 1;
        VDiv := 2;
        VIdx := 1;
        GArr[1] := 'one';
        Clear(GList);
        GList.Add('l1');
        VList := 1;
        VFn := 0;
        State.SetBad(false);
    end;

    local procedure Spoil()
    begin
        case State.Kind() of
            1:
                VDiv := 0;
            2:
                VIdx := 99;
            3:
                VList := 9;
            4:
                VFn := 1;
            7:
                State.SetBad(true);
            6:
                VTop := 0;
        end;
    end;

    local procedure Fn(): Integer
    begin
        if VFn = 1 then
            Error('boom %1', 7);
        exit(1);
    end;
}

report 61021 "NB Deep Leaf"
{
    UsageCategory = None;

    dataset
    {
        dataitem(P; "Integer")
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(cTop; Number) { }

            dataitem(C; "NB Deep Row")
            {
                DataItemTableView = sorting(PK) where(PK = const('A'));
                column(cDiv; 10 div VDiv) { }

                trigger OnAfterGetRecord()
                begin
                    VDiv := 0;
                end;
            }
        }
    }

    var
        VDiv: Integer;
}

// A source that calls no procedure of its own on a top-level item; the child item's trigger spoils it.
report 61022 "NB Deep Src"
{
    UsageCategory = None;

    dataset
    {
        dataitem(P; "NB Deep Row")
        {
            DataItemTableView = sorting(PK) where(PK = const('A'));
            column(cPlus; 1 + Fn()) { }
            column(cMeth; P.Method()) { }

            dataitem(C; "Integer")
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(cNo; Number) { }

                trigger OnAfterGetRecord()
                begin
                    if State.Shape() = 1 then
                        State.SetBad(true)
                    else
                        VFn := true;
                end;
            }
        }
    }

    var
        State: Codeunit "NB Deep State";
        Raiser: Codeunit "NB Deep Raise";
        VFn: Boolean;

    local procedure Fn(): Integer
    begin
        if VFn then
            Raiser.Raise(State.Kind());
        exit(1);
    end;
}

codeunit 61022 "NB Deep Tests"
{
    Subtype = Test;

    local procedure Seed(Kind: Integer; Shape: Integer)
    var
        Row: Record "NB Deep Row";
        State: Codeunit "NB Deep State";
    begin
        if not Row.Get('A') then begin
            Row.PK := 'A';
            Row.N := 1;
            Row.Insert();
        end;
        State.Start(Kind, Shape);
        Commit();
    end;

    local procedure Run(ReportNo: Integer; Kind: Integer; Shape: Integer)
    var
        Dump: Codeunit "NB Dump";
        Blob: Record "NB Media Src" temporary;
        Out: OutStream;
        InS: InStream;
    begin
        Seed(Kind, Shape);
        Blob.B.CreateOutStream(Out);
        Report.SaveAs(ReportNo, '', ReportFormat::Xml, Out);
        Blob.B.CreateInStream(InS);
        Error(Dump.Dump(InS));
    end;

    [Test]
    procedure D1GrandchildSpoilsDivision()
    begin
        Run(Report::"NB Deep", 1, 1);
    end;

    [Test]
    procedure D2GrandchildSpoilsIndex()
    begin
        Run(Report::"NB Deep", 2, 1);
    end;

    [Test]
    procedure D3GrandchildSpoilsList()
    begin
        Run(Report::"NB Deep", 3, 1);
    end;

    [Test]
    procedure D4GrandchildSpoilsFunction()
    begin
        Run(Report::"NB Deep", 4, 1);
    end;

    [Test]
    procedure D5GrandchildSpoilsMethod()
    begin
        Run(Report::"NB Deep", 7, 1);
    end;

    [Test]
    procedure D6GrandchildSpoilsTwoLevelsUp()
    begin
        Run(Report::"NB Deep", 6, 1);
    end;

    [Test]
    procedure E1GrandchildWithoutRowSpoils()
    begin
        Run(Report::"NB Deep", 1, 2);
    end;

    [Test]
    procedure R1GrandchildRepairsDivision()
    begin
        Run(Report::"NB Deep", 1, 3);
    end;

    [Test]
    procedure R2GrandchildRepairsMethod()
    begin
        Run(Report::"NB Deep", 7, 3);
    end;

    [Test]
    procedure C1ChildStaysSpoiled()
    begin
        Run(Report::"NB Deep", 2, 4);
    end;

    [Test]
    procedure W1NestedItemWithoutChild()
    begin
        Run(Report::"NB Deep Leaf", 1, 4);
    end;

    [Test]
    procedure S1MethodError()
    begin
        Run(Report::"NB Deep Src", 1, 1);
    end;

    [Test]
    procedure S2MethodTestField()
    begin
        Run(Report::"NB Deep Src", 2, 1);
    end;

    [Test]
    procedure S3MethodFieldError()
    begin
        Run(Report::"NB Deep Src", 3, 1);
    end;

    [Test]
    procedure S4MethodGetMissing()
    begin
        Run(Report::"NB Deep Src", 4, 1);
    end;

    [Test]
    procedure S5MethodStaleModify()
    begin
        Run(Report::"NB Deep Src", 5, 1);
    end;

    [Test]
    procedure P1PlusError()
    begin
        Run(Report::"NB Deep Src", 1, 2);
    end;

    [Test]
    procedure P2PlusTestField()
    begin
        Run(Report::"NB Deep Src", 2, 2);
    end;

    [Test]
    procedure P3PlusFieldError()
    begin
        Run(Report::"NB Deep Src", 3, 2);
    end;

    [Test]
    procedure P4PlusGetMissing()
    begin
        Run(Report::"NB Deep Src", 4, 2);
    end;

    [Test]
    procedure P5PlusStaleModify()
    begin
        Run(Report::"NB Deep Src", 5, 2);
    end;
}
