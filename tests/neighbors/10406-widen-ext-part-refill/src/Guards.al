// Review round 2 of al-runner PR 10521 (Codex reviewer), the shapes next to the measured refill of a part with an extension's
// OnAfterGetRecord. Each test returns, as the error text of the test, what the part showed and read.
//   HIGH 1: what the extension's OnAfterGetRecord does from the SetValue on (codeunit 51551 "NBX Refused Effects", apart so its
//   refusals flag no test here).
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

// Review round 2 of al-runner PR 10521, HIGH 1: what the extension's OnAfterGetRecord does from the SetValue on (an error, a
// Commit, CurrPage.Update(false), an error a TryFunction catches, a Message). The head refuses the refill (not measured); main
// read nothing at the SetValue.
codeunit 51551 "NBX Refused Effects"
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

    // HIGH 1. On "NBX Host" by OpenEdit, the extension's OnAfterGetRecord does Effect from the SetValue on (ExtError_AtRefill_Refused
    // catches the SetValue's error).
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

    [Test]
    procedure ExtError_AtRefill_Refused()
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
        Seen += Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.Close();
        Error('%1 close=%2', Seen, Log.Take());
    end;

    [Test]
    procedure ExtCommit_AtRefill_Refused()
    begin
        EffectAtRefill(4);
    end;

    [Test]
    procedure ExtUpdate_AtRefill_Refused()
    begin
        EffectAtRefill(5);
    end;

    [Test]
    procedure ExtCaughtError_AtRefill_Refused()
    begin
        EffectAtRefill(6);
    end;

    [Test]
    [HandlerFunctions('ExtMessageHandler')]
    procedure ExtMessage_AtRefill_Refused()
    begin
        EffectAtRefill(7);
    end;

    [MessageHandler]
    procedure ExtMessageHandler(Message: Text[1024])
    begin
        Log.Add('M');
    end;
}
