// The row rule: pages with OnAfterGetRecord alone, over a table with a key of three fields and a Blob.
table 77442 "HFN Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Doc Type"; Integer) { }
        field(2; "Doc No."; Code[20]) { }
        field(3; "Line No."; Integer) { }
        field(4; "Due Date"; Date) { }
        field(5; Picture; Blob) { }
    }
    keys
    {
        key(PK; "Doc Type", "Doc No.", "Line No.") { Clustered = true; }
    }

    // Docs D1, D2, .. with five lines each; the lines of a document are due on January 1 to 5.
    procedure Fill(Docs: Integer)
    var
        D: Integer;
        L: Integer;
    begin
        for D := 1 to Docs do
            for L := 1 to 5 do begin
                Rec.Init();
                Rec."Doc Type" := 1;
                Rec."Doc No." := 'D' + Format(D);
                Rec."Line No." := L;
                Rec."Due Date" := DMY2Date(L, 1, 2027);
                Rec.Insert();
            end;
    end;

    procedure Short(): Text
    begin
        exit(Rec."Doc No." + '-' + Format(Rec."Line No."));
    end;
}

codeunit 77443 "HFN Line Events"
{
    [IntegrationEvent(false, false)]
    procedure OnAfterSetFilter(var Line: Record "HFN Line")
    begin
    end;
}

// Opened with RunModal over a temporary record; it filters two fields, and it looks each row up in another temporary record.
page 77442 "HFN Lines"
{
    PageType = Worksheet;
    SourceTable = "HFN Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(DocCtl; DocNo)
                {
                    trigger OnValidate()
                    begin
                        ApplyFilters();
                    end;
                }
                field(DateCtl; ToDate)
                {
                    trigger OnValidate()
                    begin
                        ApplyFilters();
                    end;
                }
            }
            repeater(Rows)
            {
                field(LineCtl; Rec."Line No.") { }
                field(DocNoCtl; Rec."Doc No.") { }
                field(ChosenCtl; Chosen) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Act)
            {
                trigger OnAction()
                var
                    R: Record "HFN Line" temporary;
                begin
                    Log.Add('A' + Rec.Short());
                    R.Copy(Rec, true);
                    if R.FindSet() then
                        repeat
                            Log.Add('r' + R.Short());
                        until R.Next() = 0;
                end;
            }
        }
    }

    var
        Log: Codeunit "HFN Log";
        Events: Codeunit "HFN Line Events";
        TempChosen: Record "HFN Line" temporary;
        DocNo: Code[20];
        ToDate: Date;
        Chosen: Boolean;
        IsInLicense: Boolean;

    trigger OnOpenPage()
    begin
        IsInLicense := true;
        CurrPage.Editable := IsInLicense;
        if Log.GetMode() = 'later' then
            Rec.Get(1, 'D1', 3);
    end;

    trigger OnAfterGetRecord()
    begin
        Chosen := TempChosen.Get(Rec."Doc Type", Rec."Doc No.", Rec."Line No.");
        // Fields, not Rec.Short(): a call on Rec counts as one that may change Rec.
        Log.Add(Rec."Doc No." + '-' + Format(Rec."Line No."));
    end;

    procedure SetLines(var Lines: Record "HFN Line" temporary)
    begin
        Rec.Copy(Lines, true);
    end;

    local procedure ApplyFilters()
    begin
        Rec.SetRange("Doc No.");
        Rec.SetRange("Due Date");
        if DocNo <> '' then
            Rec.SetRange("Doc No.", DocNo);
        if ToDate <> 0D then
            Rec.SetRange("Due Date", 0D, ToDate);
        Events.OnAfterSetFilter(Rec);
        CurrPage.Update(false);
    end;
}

// OnAfterGetRecord sets a value a header control shows; opened on a later row.
page 77443 "HFN Lines Header"
{
    PageType = Worksheet;
    SourceTable = "HFN Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(DocCtl; DocNo)
                {
                    trigger OnValidate()
                    begin
                        Rec.SetRange("Doc No.", DocNo);
                        CurrPage.Update(false);
                    end;
                }
                field(LastCtl; LastRead) { }
                field(LineFilterCtl; LineFilter)
                {
                    trigger OnValidate()
                    begin
                        if LineFilter = 'date' then
                            Rec.SetFilter("Due Date", '>=%1', DMY2Date(4, 1, 2027))
                        else
                            Rec.SetFilter("Line No.", LineFilter);
                        CurrPage.Update(false);
                    end;
                }
            }
            repeater(Rows)
            {
                field(LineCtl; Rec."Line No.") { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Act)
            {
                trigger OnAction()
                begin
                    Log.Add('A' + Rec.Short());
                end;
            }
        }
    }

    var
        Log: Codeunit "HFN Log";
        DocNo: Code[20];
        LastRead: Text;
        LineFilter: Text;

    trigger OnOpenPage()
    begin
        CurrPage.Editable := true;
        if Log.GetMode() = 'later' then
            Rec.Get(1, 'D1', 3);
    end;

    trigger OnAfterGetRecord()
    begin
        LastRead := Rec.Short();
        Log.Add(LastRead);
    end;

    procedure SetLines(var Lines: Record "HFN Line" temporary)
    begin
        Rec.Copy(Lines, true);
    end;
}

// A List whose OnOpenPage filters on a saved value in filter group 2 and assigns CurrPage.Editable.
page 77444 "HFN Licensed List"
{
    PageType = List;
    SourceTable = "HFN Row";
    DelayedInsert = true;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(SelCtl; Sel)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        ApplyFilter();
                        CurrPage.Update(false);
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Act)
            {
                Visible = Sel <> 9;

                trigger OnAction()
                begin
                    Log.Add('A' + Rec."No.");
                end;
            }
        }
    }

    var
        Log: Codeunit "HFN Log";
        Sel: Integer;
        IsInLicense: Boolean;

    trigger OnOpenPage()
    begin
        IsInLicense := true;
        CurrPage.Editable := IsInLicense;
        if Sel = 0 then
            Sel := 1;
        ApplyFilter();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec."No.");
    end;

    local procedure ApplyFilter()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, Sel);
        Rec.FilterGroup(0);
    end;
}

// Each test ends with what it saw as its error, so the two binaries are compared on rows and triggers.
codeunit 77442 "HFN Row Rule Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "HFN Log";
        Step: Text;

    // Two documents; the filter on the second key field drops the rows before the ones that stay.
    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure Sheet_SecondDocument()
    begin
        RunLines('doc', '', 2, true);
    end;

    // One document; the date range on a field outside the key drops the last rows.
    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure Sheet_DateRange()
    begin
        RunLines('date', '', 1, true);
    end;

    // The same, opened on the last row, which the range drops: the page goes to the row before.
    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure Sheet_DateRange_LastRow()
    begin
        RunLines('date', 'last', 1, true);
    end;

    // The date range, then the document: a second filter on another field.
    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure Sheet_DateThenDocument()
    begin
        RunLines('both', '', 2, true);
    end;

    // The filter goes away again on a row: no cell, so main's answer.
    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure Sheet_FilterRemoved_Main()
    begin
        RunLines('clear', '', 2, true);
    end;

    // A filter on the last field of the key has no cell.
    [Test]
    [HandlerFunctions('HeaderHandler')]
    procedure Header_LastKeyField_Main()
    begin
        RunHeader('line', '', true);
    end;

    // A filter with only a lower end has no cell.
    [Test]
    [HandlerFunctions('HeaderHandler')]
    procedure Header_OpenRange_Main()
    begin
        RunHeader('from', '', true);
    end;

    // The filter leaves no row.
    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure Sheet_NoRow()
    begin
        RunLines('none', '', 2, true);
    end;

    // OnOpenPage leaves Rec on the third row: main's order at the open and main's answer to the filter.
    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure Sheet_LaterRow()
    begin
        RunLines('doc', 'later', 2, true);
    end;

    // The first call after such an open is the action.
    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure Sheet_LaterRow_ActionFirst()
    begin
        RunLines('act', 'later', 2, true);
    end;

    // The first call after such an open is Close: a clean pass on main, and it stays one.
    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure Sheet_LaterRow_CloseFirst()
    begin
        RunLines('close', 'later', 2, true);
    end;

    // P.Editable(false) before RunModal has no cell.
    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure Sheet_PresetNotEditable_Main()
    begin
        RunLines('doc', '', 2, false);
    end;

    // OnAfterGetRecord sets a value of the header and the page opens on a later row: the filter is refused, as on main.
    [Test]
    [HandlerFunctions('HeaderHandler')]
    procedure Header_LaterRow_Main()
    begin
        RunHeader('doc', 'later', true);
    end;

    [Test]
    [HandlerFunctions('HeaderHandler')]
    procedure Header_LaterRow_ActionFirst_Main()
    begin
        RunHeader('act', 'later', true);
    end;

    // The same page on its first row: served, whatever OnAfterGetRecord sets.
    [Test]
    [HandlerFunctions('HeaderHandler')]
    procedure Header_FirstRow()
    begin
        RunHeader('doc', '', true);
    end;

    [Test]
    [HandlerFunctions('HeaderHandler')]
    procedure Header_FirstRow_PresetNotEditable_Main()
    begin
        RunHeader('doc', '', false);
    end;

    // The page opens on the saved value; the same value again, then a value without rows.
    [Test]
    procedure List_SameValueThenNoRow()
    begin
        LicensedList(true);
    end;

    [Test]
    procedure List_NoRow()
    begin
        LicensedList(false);
    end;

    // A List with OnAfterGetRecord alone, on a row the test went to: the filter drops that row.
    [Test]
    procedure List_GoToKeyThenFilter()
    var
        P: TestPage "HFN NoNew";
    begin
        Log.Start(3, '');
        P.OpenEdit();
        P.GoToKey('K002');
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(3);
        Note(P.NoCtl.Value());
        Done();
    end;

    local procedure LicensedList(SameFirst: Boolean)
    var
        P: TestPage "HFN Licensed List";
    begin
        Log.Start(3, '');
        P.OpenEdit();
        P.SelCtl.SetValue(1);
        P.Close();
        Log.Start(3, '');
        P.OpenEdit();
        Note(P.NoCtl.Value());
        if SameFirst then begin
            P.SelCtl.SetValue(1);
            Note(P.NoCtl.Value());
        end;
        P.SelCtl.SetValue(9);
        Note(P.NoCtl.Value());
        Note(Format(P.Act.Visible()));
        Done();
    end;

    local procedure RunLines(NewStep: Text; Mode: Text; Docs: Integer; Preset: Boolean)
    var
        TempLine: Record "HFN Line" temporary;
        P: Page "HFN Lines";
    begin
        Step := NewStep;
        Log.Start(0, Mode);
        TempLine.Fill(Docs);
        // Rec.Copy hands on the row too: the first one, or the last one.
        if Mode <> 'last' then
            TempLine.FindFirst();
        P.LookupMode(true);
        P.SetLines(TempLine);
        P.Editable(Preset);
        P.RunModal();
        Done();
    end;

    local procedure RunHeader(NewStep: Text; Mode: Text; Preset: Boolean)
    var
        TempLine: Record "HFN Line" temporary;
        P: Page "HFN Lines Header";
    begin
        Step := NewStep;
        Log.Start(0, Mode);
        TempLine.Fill(2);
        TempLine.FindFirst();
        P.SetLines(TempLine);
        P.Editable(Preset);
        P.RunModal();
        Done();
    end;

    [ModalPageHandler]
    procedure LinesHandler(var P: TestPage "HFN Lines")
    begin
        Note('open');
        case Step of
            'doc':
                P.DocCtl.SetValue('D2');
            'date':
                P.DateCtl.SetValue(DMY2Date(3, 1, 2027));
            'both':
                begin
                    P.DateCtl.SetValue(DMY2Date(3, 1, 2027));
                    Note(P.DocNoCtl.Value() + '-' + P.LineCtl.Value());
                    P.DocCtl.SetValue('D2');
                end;
            'clear':
                begin
                    P.DateCtl.SetValue(DMY2Date(3, 1, 2027));
                    P.DateCtl.SetValue(0D);
                end;
            'none':
                P.DocCtl.SetValue('D9');
            'close':
                exit;
        end;
        Note(P.DocNoCtl.Value() + '-' + P.LineCtl.Value());
        P.Act.Invoke();
        Note(P.DocNoCtl.Value() + '-' + P.LineCtl.Value());
        // On the view without rows the page in lookup mode offers no OK, on main too.
        if Step <> 'none' then
            P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HeaderHandler(var P: TestPage "HFN Lines Header")
    begin
        Note('open');
        case Step of
            'doc':
                P.DocCtl.SetValue('D2');
            'line':
                P.LineFilterCtl.SetValue('4');
            'from':
                P.LineFilterCtl.SetValue('date');
        end;
        Note(P.LineCtl.Value() + ' ' + P.LastCtl.Value());
        P.Act.Invoke();
        Note(P.LineCtl.Value() + ' ' + P.LastCtl.Value());
    end;

    // The value read, between the triggers before it and after it.
    local procedure Note(Value: Text)
    begin
        Log.Add('[' + Value + ']');
    end;

    local procedure Done()
    var
        Observed: Text;
    begin
        Observed := Log.Take();
        Error(Observed);
    end;
}
