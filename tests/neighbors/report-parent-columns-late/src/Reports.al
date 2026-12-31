table 61000 "NB Src"
{
    fields
    {
        field(1; PK; Code[10]) { }
        field(2; B; Blob) { }
    }
    keys { key(K; PK) { Clustered = true; } }
}

table 61001 "NB Par"
{
    fields
    {
        field(1; PK; Integer) { }
        field(2; Own; Text[30]) { }
    }
    keys { key(K; PK) { Clustered = true; } }
}

report 61000 "NB Tree"
{
    UsageCategory = None;

    dataset
    {
        dataitem(P; "NB Par")
        {
            DataItemTableView = sorting(PK);
            column(cInt; GInt) { }
            column(cText; GText) { }
            column(cBlob; GRec.B) { }
            column(cOwn; Own) { }
            column(cFn; Tick()) { }

            dataitem(C; "Integer")
            {
                DataItemTableView = sorting(Number);
                column(cNo; Number) { }
                column(cAtC; GText) { }

                dataitem(G; "Integer")
                {
                    DataItemTableView = sorting(Number);
                    column(gNo; Number) { }

                    trigger OnPreDataItem()
                    begin
                        SetRange(Number, 1, GRows);
                        Stamp('GPre');
                    end;

                    trigger OnAfterGetRecord()
                    begin
                        Stamp('G' + Format(Number));
                    end;

                    trigger OnPostDataItem()
                    begin
                        Stamp('GPost');
                    end;
                }

                trigger OnPreDataItem()
                begin
                    SetRange(Number, 1, CRows);
                    Stamp('CPre');
                    if BreakPre then
                        CurrReport.Break();
                end;

                trigger OnAfterGetRecord()
                begin
                    Stamp('C' + Format(Number));
                    if Number in [SkipFrom .. SkipTo] then
                        CurrReport.Skip();
                    if Number = BreakAt then
                        CurrReport.Break();
                    if Number = QuitAt then
                        CurrReport.Quit();
                    if Number = FailAt then
                        Error('failed in the child');
                end;

                trigger OnPostDataItem()
                begin
                    Stamp('CPost');
                end;
            }
            dataitem(S; "Integer")
            {
                DataItemTableView = sorting(Number);
                column(sNo; Number) { }

                trigger OnPreDataItem()
                begin
                    SetRange(Number, 1, SRows);
                    Stamp('SPre');
                end;

                trigger OnAfterGetRecord()
                begin
                    Stamp('S' + Format(Number));
                end;

                trigger OnPostDataItem()
                begin
                    Stamp('SPost');
                end;
            }

            trigger OnPreDataItem()
            begin
                Stamp('PPre');
            end;

            trigger OnAfterGetRecord()
            begin
                Stamp('P' + Format(PK));
            end;

            trigger OnPostDataItem()
            begin
                Stamp('PPost');
            end;
        }
    }

    var
        GRec: Record "NB Src";
        GText: Text;
        GInt: Integer;
        Calls: Integer;
        CRows: Integer;
        GRows: Integer;
        SRows: Integer;
        SkipFrom: Integer;
        SkipTo: Integer;
        BreakAt: Integer;
        BreakPre: Boolean;
        QuitAt: Integer;
        FailAt: Integer;

    procedure Setup(NewC: Integer; NewG: Integer; NewS: Integer; NewSkipFrom: Integer; NewSkipTo: Integer; NewBreakAt: Integer; NewBreakPre: Boolean)
    begin
        CRows := NewC;
        GRows := NewG;
        SRows := NewS;
        SkipFrom := NewSkipFrom;
        SkipTo := NewSkipTo;
        BreakAt := NewBreakAt;
        BreakPre := NewBreakPre;
    end;

    procedure Stop(NewQuitAt: Integer; NewFailAt: Integer)
    begin
        QuitAt := NewQuitAt;
        FailAt := NewFailAt;
    end;

    local procedure Tick(): Text
    begin
        Calls += 1;
        exit(Format(Calls) + '@' + GText);
    end;

    local procedure Stamp(Tag: Text)
    var
        OutS: OutStream;
    begin
        GText := Tag;
        GInt += 1;
        Clear(GRec.B);
        GRec.B.CreateOutStream(OutS);
        OutS.WriteText(Tag);
        P.Own := CopyStr(Tag, 1, 30);
    end;
}

report 61001 "NB Only If Detail"
{
    UsageCategory = None;

    dataset
    {
        dataitem(P; "Integer")
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            PrintOnlyIfDetail = true;
            column(cText; GText) { }
            column(cFn; Tick()) { }

            dataitem(C; "Integer")
            {
                DataItemTableView = sorting(Number) where(Number = filter(1 .. 2));
                column(cNo; Number) { }

                trigger OnPreDataItem()
                begin
                    GText := 'CPre';
                end;

                trigger OnAfterGetRecord()
                begin
                    GText := 'C' + Format(Number);
                end;
            }

            trigger OnAfterGetRecord()
            begin
                GText := 'P';
            end;
        }
    }

    var
        GText: Text;
        Calls: Integer;

    local procedure Tick(): Text
    begin
        Calls += 1;
        exit(Format(Calls) + '@' + GText);
    end;
}

// The issue's shape: a parent reads a Blob a child item assigns.
report 61002 "NB Repro"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Header; "Integer")
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(CompanyPicture; Dummy.B) { }

            dataitem(Line; "Integer")
            {
                DataItemTableView = sorting(Number) where(Number = filter(1 .. 2));
                column(LineNo; Number) { }
                column(LinePicture; Dummy.B) { }

                trigger OnPreDataItem()
                begin
                    First := false;
                    Dummy.B := Src.B;
                end;

                trigger OnAfterGetRecord()
                begin
                    if First then
                        Clear(Dummy.B);
                    First := true;
                end;
            }
        }
    }

    trigger OnInitReport()
    begin
        Src.SetAutoCalcFields(B);
        if Src.Get('A') then;
    end;

    var
        Src: Record "NB Src";
        Dummy: Record "NB Src";
        First: Boolean;
}

// A child data item with PrintOnlyIfDetail: not measured, the read stays after OnAfterGetRecord.
report 61003 "NB Child Only If Detail"
{
    UsageCategory = None;

    dataset
    {
        dataitem(P; "Integer")
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(cText; GText) { }

            dataitem(C; "Integer")
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                PrintOnlyIfDetail = true;
                column(cNo; Number) { }

                dataitem(G; "Integer")
                {
                    DataItemTableView = sorting(Number) where(Number = const(1));
                    column(gNo; Number) { }
                }

                trigger OnAfterGetRecord()
                begin
                    GText := 'C';
                end;
            }

            trigger OnAfterGetRecord()
            begin
                GText := 'P';
            end;
        }
    }

    var
        GText: Text;
}

// A child data item without columns: not measured.
report 61004 "NB Child No Columns"
{
    UsageCategory = None;

    dataset
    {
        dataitem(P; "Integer")
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(cText; GText) { }

            dataitem(C; "Integer")
            {
                DataItemTableView = sorting(Number) where(Number = const(1));

                trigger OnAfterGetRecord()
                begin
                    GText := 'C';
                end;
            }

            trigger OnAfterGetRecord()
            begin
                GText := 'P';
            end;
        }
    }

    var
        GText: Text;
}

// A report with a report extension: not measured.
report 61005 "NB Extended"
{
    UsageCategory = None;

    dataset
    {
        dataitem(P; "Integer")
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(cText; GText) { }

            dataitem(C; "Integer")
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(cNo; Number) { }

                trigger OnAfterGetRecord()
                begin
                    GText := 'C';
                end;
            }

            trigger OnAfterGetRecord()
            begin
                GText := 'P';
            end;
        }
    }

    var
        GText: Text;
}

reportextension 61000 "NB Extension" extends "NB Extended"
{
    dataset
    {
        add(P)
        {
            column(xNo; Number) { }
        }
    }
}
