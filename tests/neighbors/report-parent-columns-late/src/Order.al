// Declared order at the late read, and which column errors are served: each test prints what the run
// gave. A failed read right after OnAfterGetRecord must not decide anything.
codeunit 61010 "NB Order State"
{
    SingleInstance = true;

    var
        Mode: Integer;

    procedure SetMode(NewMode: Integer)
    begin
        Mode := NewMode;
    end;

    procedure GetMode(): Integer
    begin
        exit(Mode);
    end;
}

report 61010 "NB Order"
{
    UsageCategory = None;

    dataset
    {
        dataitem(P; "Integer")
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(cSet; SetDivisor()) { }
            column(cDiv; 10 div VDiv) { }
            column(cList; GList.Get(VList)) { }

            dataitem(C; "Integer")
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(cNo; Number) { }
                // A column of a nested item: only the parent's errors are measured.
                column(cChild; 10 div VChild) { }

                trigger OnAfterGetRecord()
                begin
                    if State.GetMode() = 2 then
                        VDiv := 5;
                end;
            }

            trigger OnAfterGetRecord()
            begin
                VDiv := 1;
                VList := 1;
                VChild := 1;
                if State.GetMode() in [1, 2, 3] then
                    VDiv := 0;
                if State.GetMode() = 4 then
                    VList := 9;
                if State.GetMode() = 5 then
                    VChild := 0;
            end;
        }
    }

    trigger OnPreReport()
    begin
        GList.Add('one');
    end;

    var
        State: Codeunit "NB Order State";
        GList: List of [Text];
        VDiv: Integer;
        VList: Integer;
        VChild: Integer;

    local procedure SetDivisor(): Integer
    begin
        if State.GetMode() = 1 then
            VDiv := 2;
        exit(VDiv);
    end;
}

report 61011 "NB Order Flat"
{
    UsageCategory = None;

    dataset
    {
        dataitem(P; "Integer")
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(cCopy; CopyStr('abc', VPos)) { }
        }
    }

    var
        VPos: Integer;
}

codeunit 61011 "NB Order Tests"
{
    Subtype = Test;

    local procedure Run(Mode: Integer)
    var
        State: Codeunit "NB Order State";
        Dump: Codeunit "NB Dump";
        TempBlobRec: Record "NB Media Src" temporary;
        Rep: Report "NB Order";
        Out: OutStream;
        InS: InStream;
    begin
        State.SetMode(Mode);
        TempBlobRec.B.CreateOutStream(Out);
        Rep.SaveAs('', ReportFormat::Xml, Out);
        TempBlobRec.B.CreateInStream(InS);
        Error(Dump.Dump(InS));
    end;

    [Test]
    procedure O1FunctionColumnRepairs()
    begin
        Run(1);
    end;

    [Test]
    procedure O2ChildTriggerRepairs()
    begin
        Run(2);
    end;

    [Test]
    procedure O3ParentDivisorStaysZero()
    begin
        Run(3);
    end;

    [Test]
    procedure O4ParentListIndex()
    begin
        Run(4);
    end;

    [Test]
    procedure O5NestedColumnError()
    begin
        Run(5);
    end;

    [Test]
    procedure O6FlatItemError()
    var
        TempBlobRec: Record "NB Media Src" temporary;
        Rep: Report "NB Order Flat";
        Out: OutStream;
    begin
        TempBlobRec.B.CreateOutStream(Out);
        Rep.SaveAs('', ReportFormat::Xml, Out);
    end;
}
