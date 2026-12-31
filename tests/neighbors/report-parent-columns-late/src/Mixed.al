// A tree with a measured branch C (with G) beside an unmeasured item S: S is PrintOnlyIfDetail or has no
// columns, and is declared before or after C. G's trigger changes C's divisor after the read of C's own
// trigger: to another value (V rows) or to zero (E rows). Every row keeps main's answer.
report 61023 "NB Mixed OnlyDetail First"
{
    UsageCategory = None;

    dataset
    {
        dataitem(P; "Integer")
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(cP; Number) { }

            dataitem(S; "Integer")
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                PrintOnlyIfDetail = true;
                column(cS; Number) { }
            }
            dataitem(C; "NB Deep Row")
            {
                DataItemTableView = sorting(PK) where(PK = const('A'));
                column(cDiv; 10 div VDiv) { }

                dataitem(G; "Integer")
                {
                    DataItemTableView = sorting(Number) where(Number = const(1));
                    column(cG; Number) { }

                    trigger OnAfterGetRecord()
                    begin
                        VDiv := Late;
                    end;
                }

                trigger OnAfterGetRecord()
                begin
                    VDiv := 2;
                end;
            }
        }
    }

    var
        VDiv: Integer;
        Late: Integer;

    procedure SetLate(NewLate: Integer)
    begin
        Late := NewLate;
    end;
}

report 61024 "NB Mixed OnlyDetail Last"
{
    UsageCategory = None;

    dataset
    {
        dataitem(P; "Integer")
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(cP; Number) { }

            dataitem(C; "NB Deep Row")
            {
                DataItemTableView = sorting(PK) where(PK = const('A'));
                column(cDiv; 10 div VDiv) { }

                dataitem(G; "Integer")
                {
                    DataItemTableView = sorting(Number) where(Number = const(1));
                    column(cG; Number) { }

                    trigger OnAfterGetRecord()
                    begin
                        VDiv := Late;
                    end;
                }

                trigger OnAfterGetRecord()
                begin
                    VDiv := 2;
                end;
            }
            dataitem(S; "Integer")
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                PrintOnlyIfDetail = true;
                column(cS; Number) { }
            }
        }
    }

    var
        VDiv: Integer;
        Late: Integer;

    procedure SetLate(NewLate: Integer)
    begin
        Late := NewLate;
    end;
}

report 61025 "NB Mixed NoColumns First"
{
    UsageCategory = None;

    dataset
    {
        dataitem(P; "Integer")
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(cP; Number) { }

            dataitem(S; "Integer")
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
            }
            dataitem(C; "NB Deep Row")
            {
                DataItemTableView = sorting(PK) where(PK = const('A'));
                column(cDiv; 10 div VDiv) { }

                dataitem(G; "Integer")
                {
                    DataItemTableView = sorting(Number) where(Number = const(1));
                    column(cG; Number) { }

                    trigger OnAfterGetRecord()
                    begin
                        VDiv := Late;
                    end;
                }

                trigger OnAfterGetRecord()
                begin
                    VDiv := 2;
                end;
            }
        }
    }

    var
        VDiv: Integer;
        Late: Integer;

    procedure SetLate(NewLate: Integer)
    begin
        Late := NewLate;
    end;
}

report 61026 "NB Mixed NoColumns Last"
{
    UsageCategory = None;

    dataset
    {
        dataitem(P; "Integer")
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(cP; Number) { }

            dataitem(C; "NB Deep Row")
            {
                DataItemTableView = sorting(PK) where(PK = const('A'));
                column(cDiv; 10 div VDiv) { }

                dataitem(G; "Integer")
                {
                    DataItemTableView = sorting(Number) where(Number = const(1));
                    column(cG; Number) { }

                    trigger OnAfterGetRecord()
                    begin
                        VDiv := Late;
                    end;
                }

                trigger OnAfterGetRecord()
                begin
                    VDiv := 2;
                end;
            }
            dataitem(S; "Integer")
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
            }
        }
    }

    var
        VDiv: Integer;
        Late: Integer;

    procedure SetLate(NewLate: Integer)
    begin
        Late := NewLate;
    end;
}

codeunit 61023 "NB Mixed Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Row: Record "NB Deep Row";
    begin
        if not Row.Get('A') then begin
            Row.PK := 'A';
            Row.N := 1;
            Row.Insert();
        end;
        Commit();
    end;

    local procedure Dump(var Blob: Record "NB Media Src" temporary)
    var
        Dumper: Codeunit "NB Dump";
        InS: InStream;
    begin
        Blob.B.CreateInStream(InS);
        Error(Dumper.Dump(InS));
    end;

    local procedure OnlyDetailFirst(Late: Integer)
    var
        Blob: Record "NB Media Src" temporary;
        Rep: Report "NB Mixed OnlyDetail First";
        Out: OutStream;
    begin
        Seed();
        Rep.SetLate(Late);
        Blob.B.CreateOutStream(Out);
        Rep.SaveAs('', ReportFormat::Xml, Out);
        Dump(Blob);
    end;

    local procedure OnlyDetailLast(Late: Integer)
    var
        Blob: Record "NB Media Src" temporary;
        Rep: Report "NB Mixed OnlyDetail Last";
        Out: OutStream;
    begin
        Seed();
        Rep.SetLate(Late);
        Blob.B.CreateOutStream(Out);
        Rep.SaveAs('', ReportFormat::Xml, Out);
        Dump(Blob);
    end;

    local procedure NoColumnsFirst(Late: Integer)
    var
        Blob: Record "NB Media Src" temporary;
        Rep: Report "NB Mixed NoColumns First";
        Out: OutStream;
    begin
        Seed();
        Rep.SetLate(Late);
        Blob.B.CreateOutStream(Out);
        Rep.SaveAs('', ReportFormat::Xml, Out);
        Dump(Blob);
    end;

    local procedure NoColumnsLast(Late: Integer)
    var
        Blob: Record "NB Media Src" temporary;
        Rep: Report "NB Mixed NoColumns Last";
        Out: OutStream;
    begin
        Seed();
        Rep.SetLate(Late);
        Blob.B.CreateOutStream(Out);
        Rep.SaveAs('', ReportFormat::Xml, Out);
        Dump(Blob);
    end;

    [Test]
    procedure V1OnlyDetailFirstLateValue()
    begin
        OnlyDetailFirst(5);
    end;

    [Test]
    procedure E1OnlyDetailFirstLateError()
    begin
        OnlyDetailFirst(0);
    end;

    [Test]
    procedure V2OnlyDetailLastLateValue()
    begin
        OnlyDetailLast(5);
    end;

    [Test]
    procedure E2OnlyDetailLastLateError()
    begin
        OnlyDetailLast(0);
    end;

    [Test]
    procedure V3NoColumnsFirstLateValue()
    begin
        NoColumnsFirst(5);
    end;

    [Test]
    procedure E3NoColumnsFirstLateError()
    begin
        NoColumnsFirst(0);
    end;

    [Test]
    procedure V4NoColumnsLastLateValue()
    begin
        NoColumnsLast(5);
    end;

    [Test]
    procedure E4NoColumnsLastLateError()
    begin
        NoColumnsLast(0);
    end;
}
