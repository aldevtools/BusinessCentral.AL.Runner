// What a child trigger does to a waiting parent row: clears, errors, a column that fails when read
// late. Each test prints what the run gave, so the table shows main's answer beside the head's.
codeunit 61003 "NB Trace"
{
    SingleInstance = true;

    var
        Text: Text;
        CurrentMode: Integer;

    procedure Start(NewMode: Integer)
    begin
        CurrentMode := NewMode;
        Text := '';
    end;

    procedure Mode(): Integer
    begin
        exit(CurrentMode);
    end;

    procedure Add(Part: Text)
    begin
        Text += Part + ',';
    end;

    procedure Get(): Text
    begin
        exit(Text);
    end;
}

table 61002 "NB Log"
{
    fields
    {
        field(1; PK; Code[10]) { }
    }
    keys { key(K; PK) { Clustered = true; } }
}

table 61003 "NB Media Src"
{
    fields
    {
        field(1; PK; Code[10]) { }
        field(2; M; Media) { }
        field(3; B; Blob) { }
    }
    keys { key(K; PK) { Clustered = true; } }
}

report 61007 "NB High"
{
    UsageCategory = None;
    ProcessingOnly = false;

    dataset
    {
        dataitem(P; "Integer")
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(cText; GText) { }
            column(cRec; GRec.PK) { }
            column(cMedia; GMedia.M) { }
            column(cArr; GArr[GIdx + 1]) { }
            column(cDiv; 10 div GDiv) { }
            column(cFn; Fn()) { }

            dataitem(C; "Integer")
            {
                DataItemTableView = sorting(Number) where(Number = filter(1 .. 2));
                column(cNo; Number) { }

                trigger OnPreDataItem()
                begin
                    Trace.Add('CPre');
                    case Trace.Mode() of
                        1:
                            begin
                                ClearAll();
                                // ClearAll drops the item's filter, and main's run then has no end.
                                SetRange(Number, 1, 2);
                            end;
                        3, 6:
                            SetRange(Number, 9);
                        4:
                            begin
                                Clear(GText);
                                Clear(GRec);
                            end;
                    end;
                end;

                trigger OnAfterGetRecord()
                var
                    InS: InStream;
                    OutS: OutStream;
                begin
                    Trace.Add('C' + Format(Number));
                    case Trace.Mode() of
                        2:
                            ClearAll();
                        5:
                            begin
                                Clear(GText);
                                Clear(GRec);
                            end;
                        11:
                            begin
                                GBlob.B.CreateOutStream(OutS);
                                OutS.WriteText('PICT');
                                GBlob.B.CreateInStream(InS);
                                GMedia.M.ImportStream(InS, 'x');
                            end;
                        13:
                            GIdx := 99;
                        14:
                            GDiv := 0;
                        21, 23:
                            Error('CHILD');
                    end;
                end;

                trigger OnPostDataItem()
                begin
                    Trace.Add('CPost');
                    case Trace.Mode() of
                        6:
                            begin
                                Clear(GText);
                                Clear(GRec);
                            end;
                    end;
                end;
            }

            trigger OnAfterGetRecord()
            begin
                Trace.Add('P');
                GText := 'own';
                GRec.PK := 'REC';
                GArr[1] := 'one';
                GIdx := 0;
                GDiv := 1;
            end;

            trigger OnPostDataItem()
            begin
                Trace.Add('PPost');
            end;
        }
    }

    trigger OnPostReport()
    begin
        Trace.Add('PostReport');
    end;

    var
        Trace: Codeunit "NB Trace";
        GRec: Record "NB Media Src" temporary;
        GMedia: Record "NB Media Src" temporary;
        GBlob: Record "NB Media Src" temporary;
        GText: Text;
        GArr: array[3] of Text;
        GIdx: Integer;
        GDiv: Integer;

    local procedure Fn(): Text
    var
        Log: Record "NB Log";
    begin
        Trace.Add('Fn(' + GText + ')');
        if Trace.Mode() = 23 then begin
            Log.PK := 'COL';
            Log.Insert();
            Commit();
        end;
        if Trace.Mode() in [21, 22] then
            Error('COLUMN');
        exit('fn:' + GText);
    end;
}

codeunit 61004 "NB Error Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Trace: Codeunit "NB Trace";
        Helper: Codeunit "NB Dump";

    local procedure Save(): Text
    var
        Temp: Record "NB Src" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        Temp.B.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB High", '', ReportFormat::Xml, OutS);
        Temp.B.CreateInStream(InS);
        exit(Helper.Dump(InS));
    end;

    local procedure Run(Mode: Integer)
    var
        Result: Text;
    begin
        Trace.Start(Mode);
        Commit();
        Result := Save();
        Error('got %1 TRACE %2', Result, Trace.Get());
    end;

    local procedure RunStatement(Mode: Integer)
    var
        Log: Record "NB Log";
    begin
        Log.DeleteAll();
        Trace.Start(Mode);
        Commit();
        asserterror Save();
        Error('got err=%1 TRACE %2 LOG %3', GetLastErrorText(), Trace.Get(), Log.Count());
    end;

    local procedure RunUsed(Mode: Integer)
    var
        Temp: Record "NB Src" temporary;
        Log: Record "NB Log";
        OutS: OutStream;
        Ok: Boolean;
    begin
        Log.DeleteAll();
        Trace.Start(Mode);
        Commit();
        ClearLastError();
        Temp.B.CreateOutStream(OutS);
        Ok := Report.SaveAs(Report::"NB High", '', ReportFormat::Xml, OutS);
        Error('got ok=%1 err=%2 TRACE %3 LOG %4', Ok, GetLastErrorText(), Trace.Get(), Log.Count());
    end;

    [Test]
    procedure M00Plain()
    begin
        Run(0);
    end;

    [Test]
    procedure M01ClearAllPre()
    begin
        Run(1);
    end;

    [Test]
    procedure M02ClearAllGet()
    begin
        Run(2);
    end;

    [Test]
    procedure M04ClearPre()
    begin
        Run(4);
    end;

    [Test]
    procedure M05ClearGet()
    begin
        Run(5);
    end;

    [Test]
    procedure M06ClearPostNoRows()
    begin
        Run(6);
    end;

    [Test]
    procedure M11MediaGetsContent()
    begin
        Run(11);
    end;

    [Test]
    procedure M13IndexOutOfRange()
    begin
        Run(13);
    end;

    [Test]
    procedure M14DivisionByZero()
    begin
        Run(14);
    end;

    [Test]
    procedure M21BothRaise()
    begin
        RunStatement(21);
    end;

    [Test]
    procedure M21BothRaiseUsed()
    begin
        RunUsed(21);
    end;

    [Test]
    procedure M22ColumnRaises()
    begin
        RunStatement(22);
    end;

    [Test]
    procedure M22ColumnRaisesUsed()
    begin
        RunUsed(22);
    end;

    [Test]
    procedure M23ColumnCommitsChildRaises()
    begin
        RunStatement(23);
    end;

    [Test]
    procedure M23ColumnCommitsChildRaisesUsed()
    begin
        RunUsed(23);
    end;
}
