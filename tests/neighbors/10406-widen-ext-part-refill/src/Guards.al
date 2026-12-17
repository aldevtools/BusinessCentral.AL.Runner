// Review round 2 of al-runner PR 10521 (Codex reviewer), the shapes next to the measured refill of a part with an extension's
// OnAfterGetRecord. Each test returns, as the error text of the test, what the part showed and read.
//   HIGH 1: what the extension's OnAfterGetRecord does from the SetValue on (codeunit 51551 "NBX Effects"; the calls no cell
//   measures in codeunit 51553 "NBX Refused Effects", apart so their refusals flag no test there).
//   HIGH 2: the host's Next where the part's Update(false) is asked by the host's OnAfterGetCurrRecord, or by its page
//   extension's OnAfterGetRecord: main's path at the Next on both sides.
//   HIGH 3: the part without an extension at the host's Next (one or two Update(false), one Update(true), no ask with a refresh
//   left waiting): main's result on both sides.
//   HIGH 4: an extension that sets a page property, adds its field over a Text variable, or adds it with Visible = false: main's
//   path on both sides.
codeunit 51536 "NBX Guards"
{
    Subtype = Test;

    var
        Log: Codeunit "NBX Log";
        Walker: Codeunit "NBX Walker";

    local procedure Seed()
    var
        HostRow: Record "NBX Host Row";
        Stored: Record "NBX Stored";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        Stored.DeleteAll();
        Walker.SetLastDay(60);
        Walker.SetHostAsks(0);
        Walker.SetEffect(0);
        Walker.SetCurrAsks(false);
        Log.Take();
    end;

    // HIGH 2. The refill by the SetValue, then the host's Next whose OnAfterGetCurrRecord asks the part's Update(false).
    [Test]
    procedure HostNext_CurrRecordAsks_ExtPart_MainsPath()
    var
        Host: TestPage "NBX Curr Host";
        Seen: Text;
        Moved: Boolean;
    begin
        Seed();
        Host.OpenEdit();
        Host.RefillKind.SetValue(0);
        Walker.SetCurrAsks(true);
        Log.Take();
        Moved := Host.Next();
        Seen := Format(Moved) + ':' + Host.Code.Value() + ':' + Host.Lines."Day No.".Value() + '[' + Log.Take() + ']';
        Walker.SetCurrAsks(false);
        Host.Close();
        Error('%1 close=%2', Seen, Log.Take());
    end;

    // HIGH 2. The refill by the SetValue, then the host's Next whose page extension's OnAfterGetRecord asks Update(false).
    [Test]
    procedure HostNext_HostExtensionAsks_ExtPart_MainsPath()
    var
        Host: TestPage "NBX HostExt Host";
        Seen: Text;
        Moved: Boolean;
    begin
        Seed();
        Host.OpenEdit();
        Host.RefillKind.SetValue(0);
        Log.Take();
        Moved := Host.Next();
        Seen := Format(Moved) + ':' + Host.Code.Value() + ':' + Host.Lines."Day No.".Value() + '[' + Log.Take() + ']';
        Host.Close();
        Error('%1 close=%2', Seen, Log.Take());
    end;

    // HIGH 3. On "NBX Plain Host" by OpenEdit: the refill by the SetValue, then (WaitingKind not 0) a SetValue whose three asks
    // leave the part's refresh waiting, then the host's Next whose OnAfterGetRecord asks the part's Refill(HostAsks).
    local procedure PlainNextAsking(HostAsks: Integer; WaitingKind: Integer)
    var
        Host: TestPage "NBX Plain Host";
        Seen: Text;
        Moved: Boolean;
    begin
        Seed();
        Host.OpenEdit();
        Host.RefillKind.SetValue(0);
        if WaitingKind <> 0 then
            Host.RefillKind.SetValue(WaitingKind);
        Walker.SetHostAsks(HostAsks);
        Log.Take();
        Moved := Host.Next();
        Seen := Format(Moved) + ':' + Host.Lines."Day No.".Value() + '[' + Log.Take() + ']';
        Walker.SetHostAsks(0);
        Host.Close();
        Error('%1 close=%2', Seen, Log.Take());
    end;

    [Test]
    procedure HostNext_OneUpdate_PlainPart_MainsResult()
    begin
        PlainNextAsking(0, 0);
    end;

    [Test]
    procedure HostNext_TwoUpdates_PlainPart_MainsResult()
    begin
        PlainNextAsking(2, 0);
    end;

    [Test]
    procedure HostNext_UpdateTrue_PlainPart_MainsResult()
    begin
        PlainNextAsking(1, 0);
    end;

    [Test]
    procedure HostNext_NoAskWithRefreshWaiting_PlainPart_MainsResult()
    begin
        PlainNextAsking(3, 4);
    end;

    // HIGH 4. The refill by the SetValue of a host whose part's extension differs from the measured one.
    [Test]
    procedure PageProperty_ExtPart_MainsPath()
    var
        Host: TestPage "NBX Prop Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Log.Take();
        Host.RefillKind.SetValue(0);
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.Close();
        Error('%1 close=%2', Seen, Log.Take());
    end;

    [Test]
    procedure TextField_ExtPart_MainsPath()
    var
        Host: TestPage "NBX Text Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Log.Take();
        Host.RefillKind.SetValue(0);
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.Close();
        Error('%1 close=%2', Seen, Log.Take());
    end;

    [Test]
    procedure VisibleField_ExtPart_MainsPath()
    var
        Host: TestPage "NBX Visible Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Log.Take();
        Host.RefillKind.SetValue(0);
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.Close();
        Error('%1 close=%2', Seen, Log.Take());
    end;

    // Review round 6, HIGH 4: the plain part "NBX Plain Host" refilled by the SetValue in a ModalPageHandler that then raises an
    // error. No cell measures what BC reads then for a part without a page extension, so the head keeps main's result.
    [Test]
    [HandlerFunctions('PlainHandlerErrorHandler')]
    procedure HandlerError_PlainPart_MainsResult()
    var
        HostRow: Record "NBX Host Row";
    begin
        Seed();
        Walker.SetHostAsks(3);
        HostRow.SetRange(Code, 'A');
        asserterror Page.RunModal(Page::"NBX Plain Host", HostRow);
        Walker.SetHostAsks(0);
        Error('runmodal=%1 log=%2', GetLastErrorText(), Log.Take());
    end;

    [ModalPageHandler]
    procedure PlainHandlerErrorHandler(var Host: TestPage "NBX Plain Host")
    begin
        Host.RefillKind.SetValue(0);
        Log.Take();
        Error('NBX plain handler error');
    end;
}
// Review round 2 of al-runner PR 10521, HIGH 2: a host of the measured part whose OnAfterGetCurrRecord, not its
// OnAfterGetRecord, asks the part's Update(false) when the walker says so.
page 51537 "NBX Curr Host"
{
    PageType = ListPlus;
    SourceTable = "NBX Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
                field(RefillKind; RefillKind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(RefillKind);
                    end;
                }
            }
            part(Lines; "NBX Part")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        if Walker.CurrAsksRefill() then
            CurrPage.Lines.Page.Refill(0);
    end;

    var
        Walker: Codeunit "NBX Walker";
        RefillKind: Integer;
}

// HIGH 2: a host of the measured part without OnAfterGetRecord, whose page extension 51539 adds the OnAfterGetRecord that
// asks the part's Refill(HostAsks).
page 51538 "NBX HostExt Host"
{
    PageType = ListPlus;
    SourceTable = "NBX Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
                field(RefillKind; RefillKind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(RefillKind);
                    end;
                }
            }
            part(Lines; "NBX Part")
            {
                ApplicationArea = All;
            }
        }
    }

    var
        Walker: Codeunit "NBX Walker";
        RefillKind: Integer;
}

pageextension 51539 "NBX HostExt Reads" extends "NBX HostExt Host"
{
    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(Walker.HostAsks());
    end;

    var
        Walker: Codeunit "NBX Walker";
}

// HIGH 3: the part of corpus PR 2007's shape, as "NBX Part" without a page extension; kind 4 asks three Update(false),
// which no refill measures, so the part's refresh is left waiting.
page 51540 "NBX Plain Part"
{
    PageType = ListPart;
    SourceTable = "NBX Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Walker.Find(Rec, Pos, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
    end;

    var
        Walker: Codeunit "NBX Walker";
        Pos: Date;

    // Kind 0: one Update(false); 1: one Update(true); 2: two Update(false); 3: no ask; 4: three Update(false).
    procedure Refill(Kind: Integer)
    begin
        if Kind = 3 then
            exit;
        Rec.DeleteAll();
        case Kind of
            1:
                CurrPage.Update(true);
            2:
                begin
                    CurrPage.Update(false);
                    CurrPage.Update(false);
                end;
            4:
                begin
                    CurrPage.Update(false);
                    CurrPage.Update(false);
                    CurrPage.Update(false);
                end;
            else
                CurrPage.Update(false);
        end;
    end;
}

// HIGH 3: the ListPlus host of the plain part; its OnAfterGetRecord asks the part's Refill(HostAsks).
page 51541 "NBX Plain Host"
{
    PageType = ListPlus;
    SourceTable = "NBX Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
                field(RefillKind; RefillKind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(RefillKind);
                    end;
                }
            }
            part(Lines; "NBX Plain Part")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(Walker.HostAsks());
    end;

    var
        Walker: Codeunit "NBX Walker";
        RefillKind: Integer;
}

// HIGH 4: the measured part again, whose page extension 51543 also sets a page property (InsertAllowed).
page 51542 "NBX Part Prop"
{
    PageType = ListPart;
    SourceTable = "NBX Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Walker.Find(Rec, Pos, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
    end;

    var
        Walker: Codeunit "NBX Walker";
        Pos: Date;

    // Kind 0: one Update(false); 1: one Update(true); 2: two Update(false); 3: no ask.
    procedure Refill(Kind: Integer)
    begin
        if Kind = 3 then
            exit;
        Rec.DeleteAll();
        case Kind of
            1:
                CurrPage.Update(true);
            2:
                begin
                    CurrPage.Update(false);
                    CurrPage.Update(false);
                end;
            else
                CurrPage.Update(false);
        end;
    end;
}

pageextension 51543 "NBX Part Prop Ext" extends "NBX Part Prop"
{
    InsertAllowed = true;

    layout
    {
        addlast(Rows)
        {
            field(ExtDay; ExtDay) { ApplicationArea = All; Caption = 'Ext Day'; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('XR');
    end;

    var
        Log: Codeunit "NBX Log";
        ExtDay: Decimal;
}

page 51544 "NBX Prop Host"
{
    PageType = ListPlus;
    SourceTable = "NBX Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
                field(RefillKind; RefillKind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(RefillKind);
                    end;
                }
            }
            part(Lines; "NBX Part Prop")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(Walker.HostAsks());
    end;

    var
        Walker: Codeunit "NBX Walker";
        RefillKind: Integer;
}

// HIGH 4: the measured part again, whose page extension 51546 adds its field over a Text variable, not a Decimal.
page 51545 "NBX Part Text"
{
    PageType = ListPart;
    SourceTable = "NBX Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Walker.Find(Rec, Pos, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
    end;

    var
        Walker: Codeunit "NBX Walker";
        Pos: Date;

    // Kind 0: one Update(false); 1: one Update(true); 2: two Update(false); 3: no ask.
    procedure Refill(Kind: Integer)
    begin
        if Kind = 3 then
            exit;
        Rec.DeleteAll();
        case Kind of
            1:
                CurrPage.Update(true);
            2:
                begin
                    CurrPage.Update(false);
                    CurrPage.Update(false);
                end;
            else
                CurrPage.Update(false);
        end;
    end;
}

pageextension 51546 "NBX Part Text Ext" extends "NBX Part Text"
{
    layout
    {
        addlast(Rows)
        {
            field(ExtDay; ExtDay) { ApplicationArea = All; Caption = 'Ext Day'; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('XR');
    end;

    var
        Log: Codeunit "NBX Log";
        ExtDay: Text[30];
}

page 51547 "NBX Text Host"
{
    PageType = ListPlus;
    SourceTable = "NBX Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
                field(RefillKind; RefillKind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(RefillKind);
                    end;
                }
            }
            part(Lines; "NBX Part Text")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(Walker.HostAsks());
    end;

    var
        Walker: Codeunit "NBX Walker";
        RefillKind: Integer;
}

// HIGH 4: the measured part again, whose page extension 51549 adds its field with Visible = false too.
page 51548 "NBX Part Visible"
{
    PageType = ListPart;
    SourceTable = "NBX Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Walker.Find(Rec, Pos, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
    end;

    var
        Walker: Codeunit "NBX Walker";
        Pos: Date;

    // Kind 0: one Update(false); 1: one Update(true); 2: two Update(false); 3: no ask.
    procedure Refill(Kind: Integer)
    begin
        if Kind = 3 then
            exit;
        Rec.DeleteAll();
        case Kind of
            1:
                CurrPage.Update(true);
            2:
                begin
                    CurrPage.Update(false);
                    CurrPage.Update(false);
                end;
            else
                CurrPage.Update(false);
        end;
    end;
}

pageextension 51549 "NBX Part Visible Ext" extends "NBX Part Visible"
{
    layout
    {
        addlast(Rows)
        {
            field(ExtDay; ExtDay) { ApplicationArea = All; Caption = 'Ext Day'; Visible = false; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('XR');
    end;

    var
        Log: Codeunit "NBX Log";
        ExtDay: Decimal;
}

page 51550 "NBX Visible Host"
{
    PageType = ListPlus;
    SourceTable = "NBX Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
                field(RefillKind; RefillKind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(RefillKind);
                    end;
                }
            }
            part(Lines; "NBX Part Visible")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(Walker.HostAsks());
    end;

    var
        Walker: Codeunit "NBX Walker";
        RefillKind: Integer;
}

// Review rounds 2 to 4 of al-runner PR 10521: what the extension's OnAfterGetRecord does from the SetValue on (an error, a
// Commit, CurrPage.Update(false), an error a TryFunction catches, a Message, Report.Run(Id, false) of a processing-only report,
// a read of CurrPage.Editable()). The head runs each as probe PR 2155 measures (an error at the refill closes the host, one at
// the close read comes wrapped in the close's error); main read nothing at the SetValue.
codeunit 51551 "NBX Effects"
{
    Subtype = Test;

    var
        Log: Codeunit "NBX Log";
        Walker: Codeunit "NBX Walker";
        HandlerEffect: Integer;

    local procedure Seed()
    var
        HostRow: Record "NBX Host Row";
        Stored: Record "NBX Stored";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        Stored.DeleteAll();
        Walker.SetLastDay(60);
        Walker.SetHostAsks(0);
        Walker.SetEffect(0);
        Walker.SetCurrAsks(false);
        Log.Take();
    end;

    // HIGH 1 of rounds 2 and 3. On "NBX Host" by OpenEdit, the extension's OnAfterGetRecord does Effect from the SetValue on:
    // what the part read, what it logged and the rows stored.
    local procedure EffectAtRefill(Effect: Integer)
    var
        Stored: Record "NBX Stored";
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Walker.SetEffect(Effect);
        Log.Take();
        Host.RefillKind.SetValue(0);
        Walker.SetEffect(0);
        Seen := Host.Lines."Day No.".Value() + '|' + Log.Take() + ' stored=' + Format(Stored.Count());
        Host.Close();
        Seen += ' close=' + Log.Take();
        Error('%1', Seen);
    end;

    // Review round 3, HIGH 1: the same, read as an app's test reads its host: only the host's values after the SetValue.
    local procedure EffectAtRefillHostValues(Effect: Integer)
    var
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Walker.SetEffect(Effect);
        Host.RefillKind.SetValue(0);
        Walker.SetEffect(0);
        Seen := Host.Code.Value() + '|' + Host.RefillKind.Value();
        Host.Close();
        Error('%1', Seen);
    end;

    [Test]
    procedure ExtError_AtRefill()
    var
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Walker.SetEffect(3);
        Log.Take();
        asserterror Host.RefillKind.SetValue(0);
        Seen := 'error=' + GetLastErrorText() + '|';
        Walker.SetEffect(0);
        asserterror Host.Close();
        Error('%1 close=%2 log=%3', Seen, GetLastErrorText(), Log.Take());
    end;

    [Test]
    procedure ExtError_AtClose()
    var
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Host.RefillKind.SetValue(0);
        Walker.SetEffect(3);
        Seen := Host.Code.Value() + '|' + Log.Take();
        asserterror Host.Close();
        Walker.SetEffect(0);
        Error('%1 close=%2', Seen, GetLastErrorText());
    end;

    // Review round 5, HIGH 1: the error at the close read when the host closes by OK or Cancel (no Cancel action on the page: then
    // Close), and when the modal handler returns with the host open. Its own action's CurrPage.Close() is in "NBX Refused Effects".
    local procedure ErrorAtCloseBy(Kind: Text)
    begin
        EffectAtCloseBy(Kind, 3);
    end;

    local procedure EffectAtCloseBy(Kind: Text; Effect: Integer)
    var
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Host.RefillKind.SetValue(0);
        Walker.SetEffect(Effect);
        Seen := Host.Code.Value() + '|' + Log.Take();
        case Kind of
            'OK':
                asserterror Host.OK().Invoke();
            'Cancel':
                asserterror Host.Cancel().Invoke();
        end;
        Seen += ' by=' + GetLastErrorText();
        asserterror Host.Close();
        Walker.SetEffect(0);
        Error('%1 close=%2 log=%3', Seen, GetLastErrorText(), Log.Take());
    end;

    [Test]
    procedure ExtError_AtClose_ByOK()
    begin
        ErrorAtCloseBy('OK');
    end;

    [Test]
    procedure ExtError_AtClose_ByCancel()
    begin
        ErrorAtCloseBy('Cancel');
    end;

    [Test]
    [HandlerFunctions('ReturnHandler')]
    procedure ExtError_AtClose_RunModal_ByReturn()
    var
        HostRow: Record "NBX Host Row";
    begin
        Seed();
        HostRow.SetRange(Code, 'A');
        asserterror Page.RunModal(Page::"NBX Host", HostRow);
        Walker.SetEffect(0);
        Error('runmodal=%1 log=%2', GetLastErrorText(), Log.Take());
    end;

    [ModalPageHandler]
    procedure ReturnHandler(var Host: TestPage "NBX Host")
    begin
        Host.RefillKind.SetValue(0);
        Walker.SetEffect(3);
    end;

    // Review round 5b: the modal handler raises after the refill, with the error effect armed for the close read; the close read
    // still runs and RunModal raises the handler's error.
    [Test]
    [HandlerFunctions('HandlerErrorHandler')]
    procedure ExtError_AtClose_RunModal_ByHandlerError()
    var
        HostRow: Record "NBX Host Row";
    begin
        Seed();
        HostRow.SetRange(Code, 'A');
        asserterror Page.RunModal(Page::"NBX Host", HostRow);
        Walker.SetEffect(0);
        Error('runmodal=%1 log=%2', GetLastErrorText(), Log.Take());
    end;

    [ModalPageHandler]
    procedure HandlerErrorHandler(var Host: TestPage "NBX Host")
    begin
        Host.RefillKind.SetValue(0);
        Log.Take();
        Walker.SetEffect(3);
        Error('NBX handler error');
    end;

    // Review round 5, HIGH 2 and 3: an error at the second read of the refill (the row OnFindRecord('=>') found), a TestField that
    // fails at the refill and at the close read, and the error at the host's own Next by OpenEdit.
    [Test]
    procedure ExtError_AtFoundRow_AtRefill()
    var
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Walker.SetEffect(13);
        Log.Take();
        asserterror Host.RefillKind.SetValue(0);
        Seen := 'error=' + GetLastErrorText() + '|';
        Walker.SetEffect(0);
        asserterror Host.Close();
        Error('%1 close=%2 log=%3', Seen, GetLastErrorText(), Log.Take());
    end;

    [Test]
    procedure ExtTestField_AtRefill()
    var
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Walker.SetEffect(14);
        Log.Take();
        asserterror Host.RefillKind.SetValue(0);
        Seen := 'error=' + GetLastErrorText() + '|';
        Walker.SetEffect(0);
        asserterror Host.Close();
        Error('%1 close=%2 log=%3', Seen, GetLastErrorText(), Log.Take());
    end;

    [Test]
    procedure ExtTestField_AtClose()
    var
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Host.RefillKind.SetValue(0);
        Walker.SetEffect(14);
        Seen := Host.Code.Value() + '|' + Log.Take();
        asserterror Host.Close();
        Walker.SetEffect(0);
        Error('%1 close=%2', Seen, GetLastErrorText());
    end;

    [Test]
    procedure ExtError_AtHostNext()
    var
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Host.RefillKind.SetValue(0);
        Seen := Host.Code.Value() + '|' + Log.Take();
        Walker.SetEffect(3);
        asserterror Host.Next();
        Seen += ' next=' + GetLastErrorText();
        Walker.SetEffect(0);
        asserterror Host.Close();
        Error('%1 close=%2 log=%3', Seen, GetLastErrorText(), Log.Take());
    end;

    [Test]
    procedure ExtCommit_AtRefill()
    begin
        EffectAtRefill(4);
    end;

    [Test]
    procedure ExtUpdate_AtRefill()
    begin
        EffectAtRefill(5);
    end;

    [Test]
    procedure ExtCaughtError_AtRefill()
    begin
        EffectAtRefill(6);
    end;

    [Test]
    [HandlerFunctions('ExtMessageHandler')]
    procedure ExtMessage_AtRefill()
    begin
        EffectAtRefill(7);
    end;

    [Test]
    procedure ExtReport_AtRefill()
    begin
        EffectAtRefill(8);
    end;

    [Test]
    procedure ExtEditableRead_AtRefill()
    begin
        EffectAtRefill(9);
    end;

    // Review round 4, HIGH 1: Report.Run(Id, false) of a report that renders by an RDLC layout runs as anywhere (without
    // output), at the refill and at the host's close read.
    [Test]
    procedure ExtRdlcReport_AtRefill()
    begin
        EffectAtRefill(12);
    end;

    [Test]
    procedure ExtRdlcReport_AtClose()
    var
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Host.RefillKind.SetValue(0);
        Walker.SetEffect(12);
        Seen := Host.Code.Value() + '|' + Log.Take();
        Host.Close();
        Walker.SetEffect(0);
        Error('%1 close=%2', Seen, Log.Take());
    end;

    [Test]
    procedure ExtCommit_AtRefill_HostValues()
    begin
        EffectAtRefillHostValues(4);
    end;

    [Test]
    procedure ExtUpdate_AtRefill_HostValues()
    begin
        EffectAtRefillHostValues(5);
    end;

    [Test]
    procedure ExtCaughtError_AtRefill_HostValues()
    begin
        EffectAtRefillHostValues(6);
    end;

    [Test]
    [HandlerFunctions('ExtMessageHandler')]
    procedure ExtMessage_AtRefill_HostValues()
    begin
        EffectAtRefillHostValues(7);
    end;

    [Test]
    procedure ExtReport_AtRefill_HostValues()
    begin
        EffectAtRefillHostValues(8);
    end;

    [Test]
    procedure ExtEditableRead_AtRefill_HostValues()
    begin
        EffectAtRefillHostValues(9);
    end;

    [MessageHandler]
    procedure ExtMessageHandler(Message: Text[1024])
    begin
        Log.Add('M');
    end;

    // Review round 6, HIGH 1 to 3: a Commit at the close read after the modal handler's own error, a TestField on the row the
    // refill's OnFindRecord('=>') found, and a Modify of a row that does not exist at the close read.
    [Test]
    [HandlerFunctions('CommitHandlerErrorHandler')]
    procedure ExtCommit_AtClose_RunModal_ByHandlerError()
    var
        HostRow: Record "NBX Host Row";
        Stored: Record "NBX Stored";
        Seen: Text;
    begin
        Seed();
        HostRow.SetRange(Code, 'A');
        asserterror Page.RunModal(Page::"NBX Host", HostRow);
        Walker.SetEffect(0);
        Seen := StrSubstNo('runmodal=%1 log=%2 stored=%3', GetLastErrorText(), Log.Take(), StoredRow(Stored, 900));
        // The committed row stays after the test's rollback: delete it and commit, so no later test sees it.
        Stored.DeleteAll();
        Commit();
        Error('%1', Seen);
    end;

    // Review round 7, MED 1: the same write without the Commit, so the write the Commit keeps is told apart from one rolled back.
    [Test]
    [HandlerFunctions('WriteHandlerErrorHandler')]
    procedure ExtWriteNoCommit_AtClose_RunModal_ByHandlerError()
    var
        HostRow: Record "NBX Host Row";
        Stored: Record "NBX Stored";
    begin
        Seed();
        HostRow.SetRange(Code, 'A');
        asserterror Page.RunModal(Page::"NBX Host", HostRow);
        Walker.SetEffect(0);
        Error('runmodal=%1 log=%2 stored=%3', GetLastErrorText(), Log.Take(), StoredRow(Stored, 901));
    end;

    // The day stored row Id holds, or 'none'.
    local procedure StoredRow(var Stored: Record "NBX Stored"; Id: Integer): Text
    begin
        if Stored.Get(Id) then
            exit(Format(Stored."Day No."));
        exit('none');
    end;

    // Review round 7, MED 1: effect 17 writes stored row 900 and commits it at the close read; effect 18 writes row 901 only.
    [ModalPageHandler]
    procedure CommitHandlerErrorHandler(var Host: TestPage "NBX Host")
    begin
        Host.RefillKind.SetValue(0);
        Log.Take();
        Walker.SetEffect(17);
        Error('NBX handler error');
    end;

    [ModalPageHandler]
    procedure WriteHandlerErrorHandler(var Host: TestPage "NBX Host")
    begin
        Host.RefillKind.SetValue(0);
        Log.Take();
        Walker.SetEffect(18);
        Error('NBX handler error');
    end;

    [Test]
    procedure ExtTestField_AtFoundRow_AtRefill()
    var
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Walker.SetEffect(15);
        Log.Take();
        asserterror Host.RefillKind.SetValue(0);
        Seen := 'error=' + GetLastErrorText() + '|';
        Walker.SetEffect(0);
        asserterror Host.Close();
        Error('%1 close=%2 log=%3', Seen, GetLastErrorText(), Log.Take());
    end;

    // Review round 7, HIGH 2: a TestField and a FieldError on the last row the refill reads back (the extension's 42nd read) and in
    // the part's own OnAfterGetRecord at the refill. HIGH 1 to 3: the part's own errors at the close read, a Message after the modal
    // handler's own error, and the calls and codes of the close read this round serves.
    [Test]
    procedure ExtTestField_AtLastBackRow_AtRefill()
    begin
        ErrorReadAtRefill('X', 42, 12);
    end;

    [Test]
    procedure ExtFieldError_AtLastBackRow_AtRefill()
    begin
        ErrorReadAtRefill('X', 42, 14);
    end;

    [Test]
    procedure PartTestField_AtPartRead_AtRefill()
    begin
        ErrorReadAtRefill('R', 1, 12);
    end;

    [Test]
    procedure PartFieldError_AtPartRead_AtRefill()
    begin
        ErrorReadAtRefill('R', 1, 14);
    end;

    [Test]
    procedure PartTestField_AtPartRead_AtClose()
    begin
        ErrorReadAtClose('R', 1, 12);
    end;

    [Test]
    procedure PartFailedGet_AtPartRead_AtClose()
    begin
        ErrorReadAtClose('R', 1, 13);
    end;

    [Test]
    [HandlerFunctions('EffectHandlerErrorHandler,ExtMessageHandler')]
    procedure ExtMessage_AtClose_RunModal_ByHandlerError()
    begin
        EffectAtCloseByHandlerError(7);
    end;

    [Test]
    procedure ExtIsolatedStorageGet_AtClose()
    begin
        EffectAtClose(19);
    end;

    [Test]
    [HandlerFunctions('EffectHandlerErrorHandler')]
    procedure ExtIsolatedStorageGet_AtClose_RunModal_ByHandlerError()
    begin
        EffectAtCloseByHandlerError(19);
    end;

    [Test]
    procedure ExtFailedFindFirst_AtClose()
    begin
        EffectAtClose(20);
    end;

    // Review rounds 7 and 8: each source of DB:NothingInsideFilter the runner raises from a find (FindLast, FindSet, Find('-'),
    // Find('+')) at the close read and after the modal handler's error, and FindFirst and a plain relation (DB:PrimRecordNotFound)
    // by the closes probe PR 2185's round 2 measures them at.
    [Test]
    procedure ExtFailedFindLast_AtClose()
    begin
        EffectAtClose(22);
    end;

    [Test]
    [HandlerFunctions('EffectHandlerErrorHandler')]
    procedure ExtFailedFindLast_AtClose_RunModal_ByHandlerError()
    begin
        EffectAtCloseByHandlerError(22);
    end;

    [Test]
    procedure ExtFailedFindSet_AtClose()
    begin
        EffectAtClose(23);
    end;

    [Test]
    procedure ExtFailedFindMinus_AtClose()
    begin
        EffectAtClose(24);
    end;

    [Test]
    procedure ExtFailedFindPlus_AtClose()
    begin
        EffectAtClose(25);
    end;

    [Test]
    procedure ExtFailedFindFirst_AtClose_ByOK()
    begin
        EffectAtCloseBy('OK', 20);
    end;

    [Test]
    procedure ExtFailedRelation_AtClose_ByCancel()
    begin
        EffectAtCloseBy('Cancel', 21);
    end;

    // Review round 9: at the close read a measured code is served only from a call the cells raise it from. A failed Get is one,
    // the control of the calls that are not ("NBX Refused Effects").
    [Test]
    procedure ExtFailedGet_AtClose()
    begin
        EffectAtClose(28);
    end;

    [Test]
    procedure ExtFailedRelation_AtClose_ByOK()
    begin
        EffectAtCloseBy('OK', 21);
    end;

    [Test]
    procedure ExtFailedRelation_AtClose()
    begin
        EffectAtClose(21);
    end;

    // The walker's error of kind Kind at the Nth read of Which from the SetValue on: the SetValue's error, then a Close.
    local procedure ErrorReadAtRefill(Which: Text; Nth: Integer; Kind: Integer)
    var
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Walker.SetErrorRead(Which, Nth, Kind);
        Log.Take();
        asserterror Host.RefillKind.SetValue(0);
        Seen := 'error=' + GetLastErrorText() + '|';
        Walker.SetErrorRead('', 0, 0);
        asserterror Host.Close();
        Error('%1 close=%2 log=%3', Seen, GetLastErrorText(), Log.Take());
    end;

    // The same error at the close read after the refill.
    local procedure ErrorReadAtClose(Which: Text; Nth: Integer; Kind: Integer)
    var
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Host.RefillKind.SetValue(0);
        Walker.SetErrorRead(Which, Nth, Kind);
        Seen := Host.Code.Value() + '|' + Log.Take();
        asserterror Host.Close();
        Walker.SetErrorRead('', 0, 0);
        Error('%1 close=%2 log=%3', Seen, GetLastErrorText(), Log.Take());
    end;

    // Effect Effect of the extension at the close read after the refill.
    local procedure EffectAtClose(Effect: Integer)
    var
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Host.RefillKind.SetValue(0);
        Walker.SetEffect(Effect);
        Seen := Host.Code.Value() + '|' + Log.Take();
        asserterror Host.Close();
        Walker.SetEffect(0);
        Error('%1 close=%2 log=%3', Seen, GetLastErrorText(), Log.Take());
    end;

    // Effect Effect of the extension at the close read after the modal handler's own error.
    local procedure EffectAtCloseByHandlerError(Effect: Integer)
    var
        HostRow: Record "NBX Host Row";
    begin
        Seed();
        HandlerEffect := Effect;
        HostRow.SetRange(Code, 'A');
        asserterror Page.RunModal(Page::"NBX Host", HostRow);
        Walker.SetEffect(0);
        Error('runmodal=%1 log=%2', GetLastErrorText(), Log.Take());
    end;

    [ModalPageHandler]
    procedure EffectHandlerErrorHandler(var Host: TestPage "NBX Host")
    begin
        Host.RefillKind.SetValue(0);
        Log.Take();
        Walker.SetEffect(HandlerEffect);
        Error('NBX handler error');
    end;

    [Test]
    procedure ExtFailedModify_AtClose()
    var
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Host.RefillKind.SetValue(0);
        Walker.SetEffect(16);
        Seen := Host.Code.Value() + '|' + Log.Take();
        asserterror Host.Close();
        Walker.SetEffect(0);
        Error('%1 close=%2', Seen, GetLastErrorText());
    end;
}

// Review rounds 3 and 4: calls no cell measures (a Confirm, a static Report.RunModal), at
// the refill and at the host's close read; apart so their refusals flag no test of "NBX Effects".
codeunit 51553 "NBX Refused Effects"
{
    Subtype = Test;

    var
        Log: Codeunit "NBX Log";
        Walker: Codeunit "NBX Walker";

    local procedure Seed()
    var
        HostRow: Record "NBX Host Row";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.SetLastDay(60);
        Walker.SetHostAsks(0);
        Walker.SetEffect(0);
        Walker.SetCurrAsks(false);
        Log.Take();
    end;

    // On "NBX Host" by OpenEdit, the extension's OnAfterGetRecord does Effect from the SetValue on, or (AtClose) from after
    // the SetValue through the Close.
    local procedure EffectAt(Effect: Integer; AtClose: Boolean)
    var
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        if not AtClose then
            Walker.SetEffect(Effect);
        Host.RefillKind.SetValue(0);
        Walker.SetEffect(Effect);
        Seen := Host.Code.Value() + '|' + Log.Take();
        Host.Close();
        Walker.SetEffect(0);
        Error('%1 close=%2', Seen, Log.Take());
    end;

    [Test]
    [HandlerFunctions('ExtConfirmHandler')]
    procedure ExtConfirm_AtRefill_Refused()
    begin
        EffectAt(10, false);
    end;

    [Test]
    [HandlerFunctions('ExtConfirmHandler')]
    procedure ExtConfirm_AtClose_Refused()
    begin
        EffectAt(10, true);
    end;

    [Test]
    procedure ExtReportRunModal_AtRefill_Refused()
    begin
        EffectAt(11, false);
    end;

    [Test]
    procedure ExtReportRunModal_AtClose_Refused()
    begin
        EffectAt(11, true);
    end;

    // Review round 9: a measured code from a call no cell raises it from at the close read refuses: a RecordRef's FindFirst and
    // a relation to a non-key field (DB:NothingInsideFilter from Validate), and a Find('=') of the blank key on the empty stored
    // table (DB:RecordNotFound from Find). A Find('=') of a key value other than the default refuses in page code before it
    // raises (records/op_inner.rs), the control.
    [Test]
    procedure ExtFailedRecRefFindFirst_AtClose_Refused()
    begin
        EffectAt(26, true);
    end;

    [Test]
    procedure ExtFailedNonKeyRelation_AtClose_Refused()
    begin
        EffectAt(27, true);
    end;

    [Test]
    procedure ExtFindEqualsBlankKey_AtClose_Refused()
    begin
        EmptyStored();
        EffectAt(29, true);
    end;

    [Test]
    procedure ExtFindEqualsKeySet_AtClose_Refused()
    begin
        EmptyStored();
        EffectAt(30, true);
    end;

    // A measured code from a measured call on a record state or relation shape no cell runs: a failed Get of a temporary record
    // and the Validate of a conditional relation (DB:PrimRecordNotFound).
    [Test]
    procedure ExtFailedTempGet_AtClose_Refused()
    begin
        EffectAt(31, true);
    end;

    [Test]
    procedure ExtFailedConditionalRelation_AtClose_Refused()
    begin
        EffectAt(32, true);
    end;

    // Review round 10: a measured code from a measured call on a table unlike the cells' table 73870 (a table of the app with no
    // trigger): a failed Get of the system table Company and a failed Delete on a table with an OnDelete trigger.
    [Test]
    procedure ExtFailedSystemTableGet_AtClose_Refused()
    begin
        EffectAt(33, true);
    end;

    [Test]
    procedure ExtFailedDeleteWithTrigger_AtClose_Refused()
    begin
        EffectAt(34, true);
    end;

    local procedure EmptyStored()
    var
        Stored: Record "NBX Stored";
    begin
        Stored.DeleteAll();
    end;

    [ConfirmHandler]
    procedure ExtConfirmHandler(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    // Review round 5: the error at the close read when the host closes by its own action's CurrPage.Close(). BC runs no
    // OnAfterGetRecord of the host before that action after the refill (probe PR 2155); the head refuses the action, main read
    // nothing at the SetValue.
    [Test]
    procedure ExtError_AtClose_ByCloseAction_Refused()
    var
        Host: TestPage "NBX Host";
        Seen: Text;
    begin
        Seed();
        Host.OpenEdit();
        Host.RefillKind.SetValue(0);
        Walker.SetEffect(3);
        Seen := Host.Code.Value() + '|' + Log.Take();
        asserterror Host.CloseHost.Invoke();
        Seen += ' by=' + GetLastErrorText();
        asserterror Host.Close();
        Walker.SetEffect(0);
        Error('%1 close=%2 log=%3', Seen, GetLastErrorText(), Log.Take());
    end;
}
