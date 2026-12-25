// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-testing-pages
// Scope: in-scope
// Fixtures used: none
// local object: the host pages (their type, the area of their parts, their triggers), their four parts and the tables below are under
//   test (tables 62500-62503, log codeunit 62500, pages 62500-62531, test codeunit 62501). The other PendingRows*.al files use the
//   same tables, parts and log codeunit.
// Probe: which test call on a page part stores what is pending on the page: the edited or new host row, and the edited or new row of
//   another part? LinkedPartCallSavesHostEdit.al and NewHostTypedPartCallShapes.al measure it for a host with one part. This file
//   has five parts on one page (Lines, linked to the host's key; Others without a link; Extras, a CardPart; Fbx and FbxExtras in the
//   FactBoxes) and varies the call, the page type, the route that opened the page, and which part the test reached before.
//   Each cell records the log of the table and page triggers and what the calls answer at each step, and the stored rows at the end
//   (H host, L line, O other, E extra; .I insert, .M modify; P page trigger).
// Result: asserted; the values of one observe run on 28.5.
//   A_*, B_*, C_*: the first call on a part in the content area modifies the edited host row, also when the test typed the old value
//     again (C_Card_SetBack). A part in the FactBoxes leaves the edit for Close. A later call on the same part stores nothing.
//   C_Card_Fails: an error of OnModify is not raised at the call. C_Card_KeyRenamed: a typed key is not stored.
//   D_*: the first call on a part in the content area inserts a new host row whose key was typed.
//   E_*: the first call on a part, also in the FactBoxes, stores the edited or new row of another part.
// Not measured: a new host row on a List or Worksheet; a part with a Provider, a SubPageView or a link to a constant; a temporary
//   table; a new host whose part shows rows of the blank key.
// BC versions: 27-29

// singleinstance-shared-on-purpose: the PendingRows* test codeunits read one trigger log. The text is its only state, and
//   Setup() empties it (Log.Take()) at the start of each test, so no test reads what another one left.
codeunit 62500 "PPH Log"
{
    SingleInstance = true;

    var
        Txt: Text;

    procedure Add(S: Text)
    begin
        Txt += S + ';';
    end;

    procedure Take(): Text
    var
        R: Text;
    begin
        R := Txt;
        Txt := '';
        exit(R);
    end;
}

table 62500 "PPH Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; "Name"; Text[30]) { }
        field(3; "Qty"; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        Log.Add('H.I:' + Format(Rec."No.") + '/' + Format(Rec."Name") + '/' + Format(Rec."Qty"));
        if Rec."No." = 'FAIL' then
            Error('PPH insert failed');
        if Rec."No." = 'DUP' then begin
            Extra.Code := 'E1';
            Extra.Insert();
        end;
    end;

    trigger OnModify()
    begin
        Log.Add('H.M:' + Format(Rec."No.") + '/' + Format(Rec."Name") + '/' + Format(Rec."Qty"));
        case Rec.Name of
            'FAIL':
                Error('PPH modify failed');
            'EMPTY':
                Error('');
            'DIV':
                Rec.Qty := 1 div Zero;
            'FERR':
                Rec.FieldError(Name);
            'GET':
                Extra.Get('NONE');
            'EVAL':
                Evaluate(Zero, 'x');
            'CHANGE':
                begin
                    Rec.Qty := 9;
                    Error('PPH modify failed');
                end;
            'DUP':
                begin
                    Extra.Code := 'E1';
                    Extra.Insert();
                end;
            'DUPREAD':
                begin
                    Extra.Code := 'E1';
                    Extra.Insert();
                    Extra.FindFirst();
                end;
            'WRITE':
                begin
                    Extra.Code := 'W';
                    Extra.Insert();
                    Error('PPH modify failed');
                end;
        end;
    end;

    trigger OnRename()
    begin
        Log.Add('H.R:' + Format(Rec."No.") + '/' + Format(Rec."Name") + '/' + Format(Rec."Qty"));
    end;

    var
        Log: Codeunit "PPH Log";
        Extra: Record "PPH Extra";
        Zero: Integer;
}

table 62501 "PPH Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Doc No."; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; "Note"; Text[30]) { }
    }
    keys
    {
        key(PK; "Doc No.", "Line No.") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        Log.Add('L.I:' + Format(Rec."Doc No.") + '/' + Format(Rec."Line No.") + '/' + Format(Rec."Note"));
    end;

    trigger OnModify()
    begin
        Log.Add('L.M:' + Format(Rec."Doc No.") + '/' + Format(Rec."Line No.") + '/' + Format(Rec."Note"));
    end;

    trigger OnRename()
    begin
        Log.Add('L.R:' + Format(Rec."Doc No.") + '/' + Format(Rec."Line No.") + '/' + Format(Rec."Note"));
    end;

    var
        Log: Codeunit "PPH Log";
}

table 62502 "PPH Other"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; "Note"; Text[30]) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        Log.Add('O.I:' + Format(Rec."Code") + '/' + Format(Rec."Note"));
    end;

    trigger OnModify()
    begin
        Log.Add('O.M:' + Format(Rec."Code") + '/' + Format(Rec."Note"));
        if Rec.Note = 'FAIL' then
            Error('PPH other failed');
        if Rec.Note = 'DUP' then begin
            Extra.Code := 'E1';
            Extra.Insert();
        end;
    end;

    trigger OnRename()
    begin
        Log.Add('O.R:' + Format(Rec."Code") + '/' + Format(Rec."Note"));
    end;

    var
        Log: Codeunit "PPH Log";
        Extra: Record "PPH Extra";
}

table 62503 "PPH Extra"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; "Note"; Text[30]) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        Log.Add('E.I:' + Format(Rec."Code") + '/' + Format(Rec."Note"));
    end;

    trigger OnModify()
    begin
        Log.Add('E.M:' + Format(Rec."Code") + '/' + Format(Rec."Note"));
    end;

    trigger OnRename()
    begin
        Log.Add('E.R:' + Format(Rec."Code") + '/' + Format(Rec."Note"));
    end;

    var
        Log: Codeunit "PPH Log";
}

page 62500 "PPH Lines"
{
    PageType = ListPart;
    SourceTable = "PPH Line";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(KeyCtl; Rec."Line No.") { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(DoIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('DoIt');
                end;
            }
        }
    }

    var
        Log: Codeunit "PPH Log";
}

page 62501 "PPH Others"
{
    PageType = ListPart;
    SourceTable = "PPH Other";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(KeyCtl; Rec."Code") { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(DoIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('DoIt');
                end;
            }
        }
    }

    var
        Log: Codeunit "PPH Log";
}

page 62504 "PPH Extras"
{
    PageType = CardPart;
    SourceTable = "PPH Extra";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(KeyCtl; Rec."Code") { ApplicationArea = All; }
            field(NoteCtl; Rec.Note) { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(DoIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('DoIt');
                end;
            }
        }
    }

    var
        Log: Codeunit "PPH Log";
}

page 62507 "PPH Card"
{
    PageType = Card;
    SourceTable = "PPH Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            part(Lines; "PPH Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Others; "PPH Others") { ApplicationArea = All; }
            part(Extras; "PPH Extras") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Fbx; "PPH Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(FbxExtras; "PPH Extras") { ApplicationArea = All; }
        }
    }
}

page 62508 "PPH Document"
{
    PageType = Document;
    SourceTable = "PPH Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            part(Lines; "PPH Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Others; "PPH Others") { ApplicationArea = All; }
            part(Extras; "PPH Extras") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Fbx; "PPH Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(FbxExtras; "PPH Extras") { ApplicationArea = All; }
        }
    }
}

page 62509 "PPH ListPlus"
{
    PageType = ListPlus;
    SourceTable = "PPH Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            part(Lines; "PPH Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Others; "PPH Others") { ApplicationArea = All; }
            part(Extras; "PPH Extras") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Fbx; "PPH Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(FbxExtras; "PPH Extras") { ApplicationArea = All; }
        }
    }
}

page 62520 "PPH List"
{
    PageType = List;
    SourceTable = "PPH Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
                field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "PPH Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Others; "PPH Others") { ApplicationArea = All; }
            part(Extras; "PPH Extras") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Fbx; "PPH Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(FbxExtras; "PPH Extras") { ApplicationArea = All; }
        }
    }
}

page 62521 "PPH Worksheet"
{
    PageType = Worksheet;
    SourceTable = "PPH Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
                field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "PPH Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Others; "PPH Others") { ApplicationArea = All; }
            part(Extras; "PPH Extras") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Fbx; "PPH Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(FbxExtras; "PPH Extras") { ApplicationArea = All; }
        }
    }
}

page 62522 "PPH Traced Card"
{
    PageType = Card;
    SourceTable = "PPH Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            part(Lines; "PPH Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Others; "PPH Others") { ApplicationArea = All; }
            part(Extras; "PPH Extras") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Fbx; "PPH Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(FbxExtras; "PPH Extras") { ApplicationArea = All; }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('P.ins:' + Rec."No." + '/' + Rec.Name);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('P.mod:' + Rec."No." + '/' + Rec.Name);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('P.new:' + Rec."No." + '/' + Rec.Name);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('P.agr:' + Rec."No." + '/' + Rec.Name);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('P.agcr:' + Rec."No." + '/' + Rec.Name);
    end;

    var
        Log: Codeunit "PPH Log";
}

page 62531 "PPH Traced Document"
{
    PageType = Document;
    SourceTable = "PPH Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            part(Lines; "PPH Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Others; "PPH Others") { ApplicationArea = All; }
            part(Extras; "PPH Extras") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Fbx; "PPH Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(FbxExtras; "PPH Extras") { ApplicationArea = All; }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('P.ins:' + Rec."No." + '/' + Rec.Name);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('P.mod:' + Rec."No." + '/' + Rec.Name);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('P.new:' + Rec."No." + '/' + Rec.Name);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('P.agr:' + Rec."No." + '/' + Rec.Name);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('P.agcr:' + Rec."No." + '/' + Rec.Name);
    end;

    var
        Log: Codeunit "PPH Log";
}

codeunit 62501 "PPH Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "PPH Log";
        Seen: Text;

    // These run first: main then reaches them before any test it refuses, so only the change under test can differ.
    [Test]
    procedure A_Card_ExtrasSetValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        P.Extras.NoteCtl.SetValue('x');
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[] call=[H.M:H1/N1/0;]N1| host=[] close=[E.M:E1/x;] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/x,');
    end;

    [Test]
    procedure A_Document_LinesValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Document";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_ListPlus_OthersAction()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH ListPlus";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        P.Others.DoIt.Invoke();
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[] call=[H.M:H1/N1/0;DoIt;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure B_Card_LinesReached_Lines()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('before');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[]a| before=[] typed=[]a| call=[] close=[H.M:H1/N1/0;] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure D_Card_FbxValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('N');
        Snap('typed');
        Seen += Format(P.Fbx.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]| call=[] close=[H.I:N//0;] rows=H1/S1/0,H2/S2/0,N//0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure E_Card_HostValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.Others.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]S1| call=[] close=[O.M:O1/x;] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/x,O2/o2,E1/e1,');
    end;

    [Test]
    procedure E_Card_LinesSetValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.Others.NoteCtl.SetValue('x');
        Snap('typed');
        P.Lines.NoteCtl.SetValue('y');
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[] call=[O.M:O1/x;] close=[L.M:H1/10/y;] rows=H1/S1/0,H2/S2/0,H1/10/y,H1/20/b,O1/x,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_Card_LinesNext()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Lines.Next()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]Yes| call=[H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_Card_LinesGoToKey()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Lines.GoToKey('H1', 20)) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]Yes| call=[H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_Card_LinesGoToRecord()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Lines.GoToRecord(LineOf(20))) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]Yes| call=[H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_Card_LinesAsInteger()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Lines.KeyCtl.AsInteger()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]10| call=[H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_Card_LinesAssertEquals()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        P.Lines.NoteCtl.AssertEquals('a');
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[] call=[H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_Card_LinesSetFilter()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        P.Lines.Filter.SetFilter(Note, 'b');
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[] call=[H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_Card_LinesAction()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        P.Lines.DoIt.Invoke();
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[] call=[H.M:H1/N1/0;DoIt;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_Card_LinesSetValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        P.Lines.NoteCtl.SetValue('x');
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[] call=[H.M:H1/N1/0;]N1| host=[] close=[L.M:H1/10/x;] rows=H1/N1/0,H2/S2/0,H1/10/x,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_Card_LinesAssign()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        P.Lines.NoteCtl.Value := 'x';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[] call=[H.M:H1/N1/0;]N1| host=[] close=[L.M:H1/10/x;] rows=H1/N1/0,H2/S2/0,H1/10/x,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_Card_LinesFieldEditable()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Editable()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]Yes| call=[H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_Card_LinesNew()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        P.Lines.New();
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[] call=[H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_Card_LinesValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_Card_OthersValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]o1| call=[H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_Card_ExtrasValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Extras.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]e1| call=[H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_Card_FbxValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Fbx.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[]N1| host=[] close=[H.M:H1/N1/0;] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_Card_FbxExtrasValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.FbxExtras.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]e1| call=[]N1| host=[] close=[H.M:H1/N1/0;] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_Card_FbxValue_LinesValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Fbx.NoteCtl.Value()) + '|';
        Snap('fbx');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| fbx=[]a| call=[H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_ListPlus_LinesValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH ListPlus";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_List_LinesValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH List";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_List_OthersVisible()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH List";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Others.Visible()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]Yes| call=[H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_Worksheet_LinesValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Worksheet";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_TracedCard_LinesValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Traced Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[P.agr:H1/S1;P.agcr:H1/S1;] typed=[]a| call=[P.mod:H1/N1;H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_TracedDocument_OthersVisible()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Traced Document";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Others.Visible()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[P.agr:H1/S1;P.agcr:H1/S1;] typed=[]Yes| call=[P.mod:H1/N1;H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    [HandlerFunctions('H_A_Card_Modal_LinesValue')]
    procedure A_Card_Modal_LinesValue()
    var
        Host: Record "PPH Host";
    begin
        Setup();
        Host.FindFirst();
        Page.RunModal(Page::"PPH Card", Host);
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure A_Card_Run_LinesValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.Trap();
        Page.Run(Page::"PPH Card", Host);
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/N1/0;]N1| host=[] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure B_Card_LinesReached_Others()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('before');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[]a| before=[] typed=[]o1| call=[H.M:H1/N1/0;] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure B_Document_LinesReached_Others()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Document";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('before');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[]a| before=[] typed=[]o1| call=[H.M:H1/N1/0;] close=[] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure B_Card_EditTwice()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call1');
        P.NameCtl.SetValue('N2');
        Snap('typed2');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call2');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('other');
        P.Close();
        Snap('close');
        Expect('open=[]a| call1=[H.M:H1/N1/0;] typed2=[]a| call2=[]o1| other=[] close=[H.M:H1/N2/0;] rows=H1/N2/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure C_Card_SetBack()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('N1');
        P.NameCtl.SetValue('S1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/S1/0;] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure C_Card_KeyRenamed()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NoCtl.SetValue('H9');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure C_Card_Fails()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.NameCtl.SetValue('FAIL');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        P.NameCtl.SetValue('OK');
        Snap('again');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[H.M:H1/FAIL/0;]FAIL| again=[] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure D_Card_LinesValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('N');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]| call=[H.I:N//0;] close=[] rows=H1/S1/0,H2/S2/0,N//0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure D_Card_LinesVisible()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('N');
        Snap('typed');
        Seen += Format(P.Lines.Visible()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]Yes| call=[H.I:N//0;] close=[] rows=H1/S1/0,H2/S2/0,N//0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure D_Card_LinesFirst()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('N');
        Snap('typed');
        Seen += Format(P.Lines.First()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]No| call=[H.I:N//0;] close=[] rows=H1/S1/0,H2/S2/0,N//0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure D_Card_OthersValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('N');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]o1| call=[H.I:N//0;] close=[] rows=H1/S1/0,H2/S2/0,N//0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure D_Card_OthersVisible()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('N');
        Snap('typed');
        Seen += Format(P.Others.Visible()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]Yes| call=[H.I:N//0;] close=[] rows=H1/S1/0,H2/S2/0,N//0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure D_Card_ExtrasValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('N');
        Snap('typed');
        Seen += Format(P.Extras.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]e1| call=[H.I:N//0;] close=[] rows=H1/S1/0,H2/S2/0,N//0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure D_Document_LinesValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Document";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('N');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]| call=[H.I:N//0;] close=[] rows=H1/S1/0,H2/S2/0,N//0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure D_Document_OthersValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Document";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('N');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]o1| call=[H.I:N//0;] close=[] rows=H1/S1/0,H2/S2/0,N//0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure D_ListPlus_OthersValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH ListPlus";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('N');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]o1| call=[H.I:N//0;] close=[] rows=H1/S1/0,H2/S2/0,N//0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure D_TracedCard_OthersValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Traced Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('N');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[P.new:/;P.agcr:/;] typed=[]o1| call=[P.ins:N/;H.I:N//0;] close=[] rows=H1/S1/0,H2/S2/0,N//0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure D_Card_KeyName_OthersValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenNew();
        Snap('open');
        P.NoCtl.SetValue('N');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[H.I:N//0;]o1| call=[H.M:N/N1/0;] close=[] rows=H1/S1/0,H2/S2/0,N/N1/0,H1/10/a,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure E_Card_ExtrasValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.Others.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Extras.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]e1| call=[O.M:O1/x;] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/x,O2/o2,E1/e1,');
    end;

    [Test]
    procedure E_Card_LinesValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.Others.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[O.M:O1/x;] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/x,O2/o2,E1/e1,');
    end;

    [Test]
    procedure E_Card_LinesVisible()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.Others.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Lines.Visible()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]Yes| call=[O.M:O1/x;] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/x,O2/o2,E1/e1,');
    end;

    [Test]
    procedure E_Card_FbxValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.Others.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Fbx.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]a| call=[O.M:O1/x;] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/x,O2/o2,E1/e1,');
    end;

    [Test]
    procedure E_Card_HostSetValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.Others.NoteCtl.SetValue('x');
        Snap('typed');
        P.NameCtl.SetValue('N1');
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[] call=[O.M:O1/x;] close=[H.M:H1/N1/0;] rows=H1/N1/0,H2/S2/0,H1/10/a,H1/20/b,O1/x,O2/o2,E1/e1,');
    end;

    [Test]
    procedure E_Document_ExtrasValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Document";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.Others.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Extras.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]e1| call=[O.M:O1/x;] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/x,O2/o2,E1/e1,');
    end;

    [Test]
    procedure E_ListPlus_ExtrasValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH ListPlus";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.Others.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Extras.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]e1| call=[O.M:O1/x;] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/x,O2/o2,E1/e1,');
    end;

    [Test]
    procedure E_Card_ExtrasReached_ExtrasValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        Seen += Format(P.Extras.NoteCtl.Value()) + '|';
        P.Others.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Extras.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('lines');
        P.Close();
        Snap('close');
        Expect('open=[]e1| typed=[]e1| call=[]a| lines=[O.M:O1/x;] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/x,O2/o2,E1/e1,');
    end;

    [Test]
    procedure E_Card_LinesEdited_OthersValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.Lines.NoteCtl.SetValue('y');
        Snap('typed');
        Seen += Format(P.Others.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]o1| call=[L.M:H1/10/y;] close=[] rows=H1/S1/0,H2/S2/0,H1/10/y,H1/20/b,O1/o1,O2/o2,E1/e1,');
    end;

    [Test]
    procedure E_Card_NewKey_ExtrasValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.Others.New();
        P.Others.KeyCtl.SetValue('Z');
        Snap('typed');
        Seen += Format(P.Extras.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[]e1| call=[O.I:Z/;] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,Z/,E1/e1,');
    end;

    [Test]
    procedure E_Card_NewNote_ExtrasValue()
    var
        Host: Record "PPH Host";
        P: TestPage "PPH Card";
    begin
        Setup();
        Host.FindFirst();
        P.OpenEdit();
        Snap('open');
        P.Others.New();
        P.Others.KeyCtl.SetValue('Z');
        P.Others.NoteCtl.SetValue('x');
        Snap('typed');
        Seen += Format(P.Extras.NoteCtl.Value()) + '|';
        Snap('call');
        P.Close();
        Snap('close');
        Expect('open=[] typed=[O.I:Z/;]e1| call=[O.M:Z/x;] close=[] rows=H1/S1/0,H2/S2/0,H1/10/a,H1/20/b,O1/o1,O2/o2,Z/x,E1/e1,');
    end;

    [ModalPageHandler]
    procedure H_A_Card_Modal_LinesValue(var P: TestPage "PPH Card")
    begin
        Snap('open');
        P.NameCtl.SetValue('N1');
        Snap('typed');
        Seen += Format(P.Lines.NoteCtl.Value()) + '|';
        Snap('call');
        Seen += Format(P.NameCtl.Value()) + '|';
        Snap('host');
    end;

    local procedure Setup()
    var
        Host: Record "PPH Host";
        Line: Record "PPH Line";
        Other: Record "PPH Other";
        Extra: Record "PPH Extra";
    begin
        Host.DeleteAll();
        Line.DeleteAll();
        Other.DeleteAll();
        Extra.DeleteAll();
        Host."No." := 'H1';
        Host.Name := 'S1';
        Host.Insert();
        Host."No." := 'H2';
        Host.Name := 'S2';
        Host.Insert();
        AddLine('H1', 10, 'a');
        AddLine('H1', 20, 'b');
        Other.Code := 'O1';
        Other.Note := 'o1';
        Other.Insert();
        Other.Code := 'O2';
        Other.Note := 'o2';
        Other.Insert();
        Extra.Code := 'E1';
        Extra.Note := 'e1';
        Extra.Insert();
        Seen := '';
        Log.Take();
    end;

    local procedure AddLine(Doc: Code[10]; No: Integer; Note: Text[30])
    var
        Line: Record "PPH Line";
    begin
        Line."Doc No." := Doc;
        Line."Line No." := No;
        Line.Note := Note;
        Line.Insert();
    end;

    local procedure LineOf(No: Integer): Record "PPH Line"
    var
        Line: Record "PPH Line";
    begin
        Line.Get('H1', No);
        exit(Line);
    end;

    local procedure Snap(Tag: Text)
    begin
        Seen += ' ' + Tag + '=[' + Log.Take() + ']';
    end;

    local procedure Expect(Expected: Text)
    var
        Host: Record "PPH Host";
        Line: Record "PPH Line";
        Other: Record "PPH Other";
        Extra: Record "PPH Extra";
    begin
        Seen += ' rows=';
        if Host.FindSet() then
            repeat
                Seen += Host."No." + '/' + Host.Name + '/' + Format(Host.Qty) + ',';
            until Host.Next() = 0;
        if Line.FindSet() then
            repeat
                Seen += Line."Doc No." + '/' + Format(Line."Line No.") + '/' + Line.Note + ',';
            until Line.Next() = 0;
        if Other.FindSet() then
            repeat
                Seen += Other.Code + '/' + Other.Note + ',';
            until Other.Next() = 0;
        if Extra.FindSet() then
            repeat
                Seen += Extra.Code + '/' + Extra.Note + ',';
            until Extra.Next() = 0;
        if Seen.Trim() <> Expected then
            Error('%1', Seen);
    end;
}
