// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testfield/testfield-setvalue-method
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-tablerelation-property
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
// local object: the control's TableRelation on a Text page variable of a dialog page is the property under test.
// Probe (al-runner issue 10445, follow-up of corpus pull requests 1646, 1665 and 1668): TestPage <control>.SetValue into a
//   Text[1024] page variable with a TableRelation, on a ConfirmationDialog, a StandardDialog, a NavigatePage and, for
//   comparison, a Card (Card_*), all without a source table, opened by RunModal with a handler that calls SetValue (Confirm_*,
//   Standard_*, Navigate_*, Card_*) and, per dialog type, with OpenEdit (Open*_Project). Per page type the cells are:
//   - Project: the relation to the table (an empty entry, the exact key, upper and lower case, a prefix of two keys and of
//     one, no row, a key that is digits only, and the entry of spaces only, padded entries and an entry longer than the key);
//   - KeyField: the relation to the key field by name; Filtered: one where(Field = const(x)) on a Boolean field, inside,
//     inside in lower case, a prefix inside, and an exact key outside the filter; NonKey: the relation to a field in no key;
//   - IntegerKey: a key with SQLDataType = Integer; CaptionML: a table with CaptionML = ENU.
//   The later cells repeat these on the other ways of reaching a control: a control that holds a value (_Held, _Held2 to
//   _Held4, _HeldMore, _HeldMore2, _HeldInt, _HeldKey), a Text filter (_TextFilter, _TextFilter2), an Integer entry
//   (_IntegerValue), the table and key captions (_Captions, _KeyCaptionML, _IntKeyCaptionML), a variable shorter than the
//   text or the key (_ShortVar, _ShortVar2), entries of spaces and padded entries (_Spaces, _Spaces2, _IntKeyPadded,
//   _CaptionMLPadded, _PaddedShapes), a control that is not editable (_ReadOnly, Open*_ReadOnly), OpenView (Open*_View),
//   OpenNew (Open*_New; OpenCard_New: a Card fails at the open with DB:ClientInsertDenied), OpenNew over a held value (Open*_NewHeld: the
//   page's OnOpenPage takes the value from the single-instance codeunit "NB SVC Held") and Page.Run with a PageHandler (Run*_Page).
//   Each cell records: set = "ok" or "E: <GetLastErrorText> | <GetLastErrorCode>"; value = the control's Value() afterwards;
//   validated = how often the control's OnValidate ran; readback = the page variable's value after the dialog.
//   Measured on a local BC 27.5, 28.5 and 29.0 (Linux, W1, en-US session) by the observation form of this file; the three
//   majors gave the same readings in every cell, so they hold on every version with no version guard.
// BC versions: 27, 28, 29 by CI
table 50200 "NB SVC Project"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; Active; Boolean) { }
    }

    keys { key(PK; "Code") { Clustered = true; } }
}

table 50201 "NB SVC Num"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { SQLDataType = Integer; }
    }

    keys { key(PK; "Code") { Clustered = true; } }
}

table 50202 "NB SVC CapML"
{
    CaptionML = ENU = 'Book ML';
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
    }

    keys { key(PK; "Code") { Clustered = true; } }
}

table 50203 "NB SVC Caps"
{
    Caption = 'Book';
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { Caption = 'Ident'; }
    }

    keys { key(PK; "Code") { Clustered = true; } }
}

table 50204 "NB SVC KeyML"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { CaptionML = ENU = 'Code ML'; }
    }

    keys { key(PK; "Code") { Clustered = true; } }
}

table 50205 "NB SVC NumML"
{
    CaptionML = ENU = 'Number ML';
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { SQLDataType = Integer; }
    }

    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 50201 "NB SVC Held"
{
    SingleInstance = true;

    var
        Armed: Boolean;
        ArmedControl: Integer;
        ArmedText: Text;

    procedure Arm(C: Integer; V: Text)
    begin
        Armed := true;
        ArmedControl := C;
        ArmedText := V;
    end;

    procedure Take(var C: Integer; var V: Text): Boolean
    begin
        if not Armed then
            exit(false);
        Armed := false;
        C := ArmedControl;
        V := ArmedText;
        exit(true);
    end;
}

page 50200 "NB SVC Confirm"
{
    PageType = ConfirmationDialog;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(ProjectCtl; ProjectFilter)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project";
                trigger OnValidate()
                begin
                    Validated += 1;
                end;
            }
            field(KeyCtl; KeyText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project"."Code";
            }
            field(FiltCtl; FiltText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project" where(Active = const(true));
            }
            field(NameCtl; NameText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project".Name;
            }
            field(SqlCtl; SqlText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Num";
            }
            field(CapCtl; CapText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC CapML";
            }
            field(TFiltCtl; TFiltText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project" where(Name = const('Shared'));
                
            }
            field(CapsCtl; CapsText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Caps";
                
            }
            field(KeyMLCtl; KeyMLText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC KeyML";
                
            }
            field(ShortCtl; ShortText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project";
                
            }
            field(NumMLCtl; NumMLText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC NumML";
                
            }
            field(RoCtl; RoText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project";
                Editable = false;
            }
            field(ValidatedCtl; Validated) { ApplicationArea = All; Editable = false; }
        }
    }

    var
        ProjectFilter: Text[1024];
        KeyText: Text[1024];
        FiltText: Text[1024];
        NameText: Text[1024];
        SqlText: Text[1024];
        CapText: Text[1024];
        TFiltText: Text[1024];
        CapsText: Text[1024];
        KeyMLText: Text[1024];
        ShortText: Text[10];
        NumMLText: Text[1024];
        RoText: Text[1024];
        Validated: Integer;

    procedure ReadBack(): Text
    begin
        exit(ProjectFilter);
    end;

    trigger OnOpenPage()
    var
        Box: Codeunit "NB SVC Held";
        BoxControl: Integer;
        BoxText: Text;
    begin
        if Box.Take(BoxControl, BoxText) then
            SetHeld(BoxControl, BoxText);
    end;

    procedure SetHeld(C: Integer; V: Text)
    begin
        case C of
            0:
                ProjectFilter := CopyStr(V, 1, 1024);
            1:
                KeyText := CopyStr(V, 1, 1024);
            2:
                FiltText := CopyStr(V, 1, 1024);
            3:
                NameText := CopyStr(V, 1, 1024);
            4:
                SqlText := CopyStr(V, 1, 1024);
            5:
                CapText := CopyStr(V, 1, 1024);
            6:
                TFiltText := CopyStr(V, 1, 1024);
            7:
                CapsText := CopyStr(V, 1, 1024);
            8:
                KeyMLText := CopyStr(V, 1, 1024);
            9:
                ShortText := CopyStr(V, 1, 10);
            10:
                NumMLText := CopyStr(V, 1, 1024);
        end;
    end;
}

page 50201 "NB SVC Standard"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(ProjectCtl; ProjectFilter)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project";
                trigger OnValidate()
                begin
                    Validated += 1;
                end;
            }
            field(KeyCtl; KeyText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project"."Code";
            }
            field(FiltCtl; FiltText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project" where(Active = const(true));
            }
            field(NameCtl; NameText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project".Name;
            }
            field(SqlCtl; SqlText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Num";
            }
            field(CapCtl; CapText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC CapML";
            }
            field(TFiltCtl; TFiltText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project" where(Name = const('Shared'));
                
            }
            field(CapsCtl; CapsText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Caps";
                
            }
            field(KeyMLCtl; KeyMLText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC KeyML";
                
            }
            field(ShortCtl; ShortText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project";
                
            }
            field(NumMLCtl; NumMLText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC NumML";
                
            }
            field(RoCtl; RoText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project";
                Editable = false;
            }
            field(ValidatedCtl; Validated) { ApplicationArea = All; Editable = false; }
        }
    }

    var
        ProjectFilter: Text[1024];
        KeyText: Text[1024];
        FiltText: Text[1024];
        NameText: Text[1024];
        SqlText: Text[1024];
        CapText: Text[1024];
        TFiltText: Text[1024];
        CapsText: Text[1024];
        KeyMLText: Text[1024];
        ShortText: Text[10];
        NumMLText: Text[1024];
        RoText: Text[1024];
        Validated: Integer;

    procedure ReadBack(): Text
    begin
        exit(ProjectFilter);
    end;

    trigger OnOpenPage()
    var
        Box: Codeunit "NB SVC Held";
        BoxControl: Integer;
        BoxText: Text;
    begin
        if Box.Take(BoxControl, BoxText) then
            SetHeld(BoxControl, BoxText);
    end;

    procedure SetHeld(C: Integer; V: Text)
    begin
        case C of
            0:
                ProjectFilter := CopyStr(V, 1, 1024);
            1:
                KeyText := CopyStr(V, 1, 1024);
            2:
                FiltText := CopyStr(V, 1, 1024);
            3:
                NameText := CopyStr(V, 1, 1024);
            4:
                SqlText := CopyStr(V, 1, 1024);
            5:
                CapText := CopyStr(V, 1, 1024);
            6:
                TFiltText := CopyStr(V, 1, 1024);
            7:
                CapsText := CopyStr(V, 1, 1024);
            8:
                KeyMLText := CopyStr(V, 1, 1024);
            9:
                ShortText := CopyStr(V, 1, 10);
            10:
                NumMLText := CopyStr(V, 1, 1024);
        end;
    end;
}

page 50202 "NB SVC Navigate"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(ProjectCtl; ProjectFilter)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project";
                trigger OnValidate()
                begin
                    Validated += 1;
                end;
            }
            field(KeyCtl; KeyText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project"."Code";
            }
            field(FiltCtl; FiltText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project" where(Active = const(true));
            }
            field(NameCtl; NameText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project".Name;
            }
            field(SqlCtl; SqlText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Num";
            }
            field(CapCtl; CapText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC CapML";
            }
            field(TFiltCtl; TFiltText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project" where(Name = const('Shared'));
                
            }
            field(CapsCtl; CapsText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Caps";
                
            }
            field(KeyMLCtl; KeyMLText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC KeyML";
                
            }
            field(ShortCtl; ShortText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project";
                
            }
            field(NumMLCtl; NumMLText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC NumML";
                
            }
            field(RoCtl; RoText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project";
                Editable = false;
            }
            field(ValidatedCtl; Validated) { ApplicationArea = All; Editable = false; }
        }
    }

    var
        ProjectFilter: Text[1024];
        KeyText: Text[1024];
        FiltText: Text[1024];
        NameText: Text[1024];
        SqlText: Text[1024];
        CapText: Text[1024];
        TFiltText: Text[1024];
        CapsText: Text[1024];
        KeyMLText: Text[1024];
        ShortText: Text[10];
        NumMLText: Text[1024];
        RoText: Text[1024];
        Validated: Integer;

    procedure ReadBack(): Text
    begin
        exit(ProjectFilter);
    end;

    trigger OnOpenPage()
    var
        Box: Codeunit "NB SVC Held";
        BoxControl: Integer;
        BoxText: Text;
    begin
        if Box.Take(BoxControl, BoxText) then
            SetHeld(BoxControl, BoxText);
    end;

    procedure SetHeld(C: Integer; V: Text)
    begin
        case C of
            0:
                ProjectFilter := CopyStr(V, 1, 1024);
            1:
                KeyText := CopyStr(V, 1, 1024);
            2:
                FiltText := CopyStr(V, 1, 1024);
            3:
                NameText := CopyStr(V, 1, 1024);
            4:
                SqlText := CopyStr(V, 1, 1024);
            5:
                CapText := CopyStr(V, 1, 1024);
            6:
                TFiltText := CopyStr(V, 1, 1024);
            7:
                CapsText := CopyStr(V, 1, 1024);
            8:
                KeyMLText := CopyStr(V, 1, 1024);
            9:
                ShortText := CopyStr(V, 1, 10);
            10:
                NumMLText := CopyStr(V, 1, 1024);
        end;
    end;
}

page 50203 "NB SVC Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(ProjectCtl; ProjectFilter)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project";
                trigger OnValidate()
                begin
                    Validated += 1;
                end;
            }
            field(KeyCtl; KeyText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project"."Code";
            }
            field(FiltCtl; FiltText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project" where(Active = const(true));
            }
            field(NameCtl; NameText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project".Name;
            }
            field(SqlCtl; SqlText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Num";
            }
            field(CapCtl; CapText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC CapML";
            }
            field(TFiltCtl; TFiltText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project" where(Name = const('Shared'));
                
            }
            field(CapsCtl; CapsText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Caps";
                
            }
            field(KeyMLCtl; KeyMLText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC KeyML";
                
            }
            field(ShortCtl; ShortText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project";
                
            }
            field(NumMLCtl; NumMLText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC NumML";
                
            }
            field(RoCtl; RoText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVC Project";
                Editable = false;
            }
            field(ValidatedCtl; Validated) { ApplicationArea = All; Editable = false; }
        }
    }

    var
        ProjectFilter: Text[1024];
        KeyText: Text[1024];
        FiltText: Text[1024];
        NameText: Text[1024];
        SqlText: Text[1024];
        CapText: Text[1024];
        TFiltText: Text[1024];
        CapsText: Text[1024];
        KeyMLText: Text[1024];
        ShortText: Text[10];
        NumMLText: Text[1024];
        RoText: Text[1024];
        Validated: Integer;

    procedure ReadBack(): Text
    begin
        exit(ProjectFilter);
    end;

    trigger OnOpenPage()
    var
        Box: Codeunit "NB SVC Held";
        BoxControl: Integer;
        BoxText: Text;
    begin
        if Box.Take(BoxControl, BoxText) then
            SetHeld(BoxControl, BoxText);
    end;

    procedure SetHeld(C: Integer; V: Text)
    begin
        case C of
            0:
                ProjectFilter := CopyStr(V, 1, 1024);
            1:
                KeyText := CopyStr(V, 1, 1024);
            2:
                FiltText := CopyStr(V, 1, 1024);
            3:
                NameText := CopyStr(V, 1, 1024);
            4:
                SqlText := CopyStr(V, 1, 1024);
            5:
                CapText := CopyStr(V, 1, 1024);
            6:
                TFiltText := CopyStr(V, 1, 1024);
            7:
                CapsText := CopyStr(V, 1, 1024);
            8:
                KeyMLText := CopyStr(V, 1, 1024);
            9:
                ShortText := CopyStr(V, 1, 10);
            10:
                NumMLText := CopyStr(V, 1, 1024);
        end;
    end;
}

codeunit 50200 "NB SVC Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Typed: Text;
        Seen: Text;
        Ctl: Integer;
        HeldText: Text;
        HeldOn: Boolean;
        TypedInt: Integer;
        UseInt: Boolean;

    local procedure Seed()
    var
        Project: Record "NB SVC Project";
        Num: Record "NB SVC Num";
        Cap: Record "NB SVC CapML";
        Caps: Record "NB SVC Caps";
        KeyML: Record "NB SVC KeyML";
        NumML: Record "NB SVC NumML";
    begin
        Project.DeleteAll();
        Num.DeleteAll();
        Cap.DeleteAll();
        Caps.DeleteAll();
        KeyML.DeleteAll();
        NumML.DeleteAll();
        Caps."Code" := 'CP1';
        Caps.Insert();
        KeyML."Code" := 'KM1';
        KeyML.Insert();
        NumML."Code" := '5';
        NumML.Insert();
        NumML."Code" := '12';
        NumML.Insert();
        NumML."Code" := '123';
        NumML.Insert();
        AddProject('LONGKEY-0001', 'Long', true);
        AddProject('PRJ-001', 'Shared', true);
        AddProject('PRJ-002', 'Shared', true);
        AddProject('1234', 'Num', true);
        AddProject('ABC', 'Other', true);
        AddProject('XYA', 'Hidden', false);
        AddProject('XYZ', 'Hidden', false);
        Num."Code" := '5';
        Num.Insert();
        Num."Code" := '12';
        Num.Insert();
        Num."Code" := '123';
        Num.Insert();
        Cap."Code" := 'ML1';
        Cap.Insert();
    end;

    local procedure AddProject(C: Code[20]; N: Text[30]; A: Boolean)
    var
        Project: Record "NB SVC Project";
    begin
        Project."Code" := C;
        Project.Name := N;
        Project.Active := A;
        Project.Insert();
    end;

    local procedure Outcome(Ok: Boolean): Text
    begin
        if Ok then
            exit('ok');
        exit('E: ' + GetLastErrorText() + ' | ' + GetLastErrorCode());
    end;


    [TryFunction]
    local procedure TryConfirm(var TP: TestPage "NB SVC Confirm")
    begin
        if UseInt then begin
            case Ctl of
                0:
                    TP.ProjectCtl.SetValue(TypedInt);
                4:
                    TP.SqlCtl.SetValue(TypedInt);
            end;
            exit;
        end;
        case Ctl of
            0:
                TP.ProjectCtl.SetValue(Typed);
            1:
                TP.KeyCtl.SetValue(Typed);
            2:
                TP.FiltCtl.SetValue(Typed);
            3:
                TP.NameCtl.SetValue(Typed);
            4:
                TP.SqlCtl.SetValue(Typed);
            5:
                TP.CapCtl.SetValue(Typed);
            6:
                TP.TFiltCtl.SetValue(Typed);
            7:
                TP.CapsCtl.SetValue(Typed);
            8:
                TP.KeyMLCtl.SetValue(Typed);
            9:
                TP.ShortCtl.SetValue(Typed);
            10:
                TP.NumMLCtl.SetValue(Typed);
            11:
                TP.RoCtl.SetValue(Typed);
        end;
    end;

    local procedure ReadConfirm(var TP: TestPage "NB SVC Confirm"): Text
    begin
        case Ctl of
            0:
                exit(TP.ProjectCtl.Value());
            1:
                exit(TP.KeyCtl.Value());
            2:
                exit(TP.FiltCtl.Value());
            3:
                exit(TP.NameCtl.Value());
            4:
                exit(TP.SqlCtl.Value());
            5:
                exit(TP.CapCtl.Value());
            6:
                exit(TP.TFiltCtl.Value());
            7:
                exit(TP.CapsCtl.Value());
            8:
                exit(TP.KeyMLCtl.Value());
            9:
                exit(TP.ShortCtl.Value());
            10:
                exit(TP.NumMLCtl.Value());
            11:
                exit(TP.RoCtl.Value());
        end;
    end;

    [ModalPageHandler]
    procedure HConfirm(var TP: TestPage "NB SVC Confirm")
    begin
        ClearLastError();
        Seen := 'set=' + Outcome(TryConfirm(TP)) + ' value=[' + ReadConfirm(TP) + '] validated=' + TP.ValidatedCtl.Value();
        TP.Yes().Invoke();
    end;

    [PageHandler]
    procedure PConfirm(var TP: TestPage "NB SVC Confirm")
    begin
        ClearLastError();
        Seen := 'set=' + Outcome(TryConfirm(TP)) + ' value=[' + ReadConfirm(TP) + '] validated=' + TP.ValidatedCtl.Value();
        TP.Close();
    end;

    local procedure RunConfirm(Control: Integer; Entry: Text): Text
    var
        Dlg: Page "NB SVC Confirm";
    begin
        Seed();
        Ctl := Control;
        Typed := Entry;
        Seen := '';
        if HeldOn then
            Dlg.SetHeld(Control, HeldText);
        HeldOn := false;
        Dlg.RunModal();
        exit(Seen + ' readback=[' + Dlg.ReadBack() + ']');
    end;

    local procedure RunHeldConfirm(Control: Integer; Held: Text; Entry: Text): Text
    begin
        HeldOn := true;
        HeldText := Held;
        exit(RunConfirm(Control, Entry));
    end;

    local procedure RunIntConfirm(Control: Integer; Entry: Integer): Text
    var
        Result: Text;
    begin
        UseInt := true;
        TypedInt := Entry;
        Result := RunConfirm(Control, '');
        UseInt := false;
        exit(Result);
    end;

    local procedure RunIntHeldConfirm(Control: Integer; Entry: Integer): Text
    begin
        HeldOn := true;
        HeldText := 'HELD';
        exit(RunIntConfirm(Control, Entry));
    end;

    local procedure RunPageConfirm(Control: Integer; Entry: Text): Text
    var
        Dlg: Page "NB SVC Confirm";
    begin
        Seed();
        Ctl := Control;
        Typed := Entry;
        Seen := '';
        Dlg.Run();
        exit(Seen);
    end;

    local procedure OpenConfirm(Entry: Text): Text
    begin
        exit(OpenModeConfirm(0, 0, Entry));
    end;

    // Mode 0 OpenEdit, 1 OpenView, 2 OpenNew.
    local procedure OpenModeConfirm(Mode: Integer; Control: Integer; Entry: Text): Text
    var
        TP: TestPage "NB SVC Confirm";
        Box: Codeunit "NB SVC Held";
    begin
        Seed();
        Ctl := Control;
        Typed := Entry;
        if HeldOn then
            Box.Arm(Control, HeldText);
        HeldOn := false;
        case Mode of
            0:
                TP.OpenEdit();
            1:
                TP.OpenView();
            2:
                TP.OpenNew();
        end;
        ClearLastError();
        Seen := 'set=' + Outcome(TryConfirm(TP)) + ' value=[' + ReadConfirm(TP) + '] validated=' + TP.ValidatedCtl.Value();
        TP.Close();
        exit(Seen);
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_Project()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunConfirm(0, ''));
        Observer.Observe('Exact', RunConfirm(0, 'PRJ-001'));
        Observer.Observe('OtherCase', RunConfirm(0, 'prj-001'));
        Observer.Observe('PrefixTwo', RunConfirm(0, 'PRJ'));
        Observer.Observe('PrefixOne', RunConfirm(0, 'PRJ-00'));
        Observer.Observe('NoRow', RunConfirm(0, 'ZZZ'));
        Observer.Observe('NumExact', RunConfirm(0, '1234'));
        Observer.Observe('NumPrefix', RunConfirm(0, '12'));
        Observer.Observe('NumNoRow', RunConfirm(0, '99'));
        Observer.Expect('Empty', 'set=ok value=[] validated=1 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('OtherCase', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('PrefixTwo', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('PrefixOne', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NumExact', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('NumPrefix', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('NumNoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''99'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_Project2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Padded', RunConfirm(0, 'PRJ-001 '));
        Observer.Observe('TooLong', RunConfirm(0, 'PRJ-001XXXXXXXXXXXXXXXXXXXXX'));
        Observer.Observe('Blank', RunConfirm(0, '  '));
        Observer.Observe('SpaceOne', RunConfirm(0, ' '));
        Observer.Observe('PadLead', RunConfirm(0, ' PRJ-001'));
        Observer.Observe('PadTrail2', RunConfirm(0, 'PRJ-001  '));
        Observer.Observe('PadLeadPrefix', RunConfirm(0, ' PRJ'));
        Observer.Observe('PadTrailPrefix', RunConfirm(0, 'PRJ '));
        Observer.Observe('PadNoRow', RunConfirm(0, ' ZZZ'));
        Observer.Expect('Padded', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('TooLong', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The length of the string is 28, but it must be less than or equal to 20 characters. Value: PRJ-001XXXXXXXXXXXXXXXXXXXXX'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('SpaceOne', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadLead', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('PadTrail2', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('PadLeadPrefix', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''PRJ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadTrailPrefix', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''PRJ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadNoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_KeyField()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunConfirm(1, ''));
        Observer.Observe('Exact', RunConfirm(1, 'PRJ-001'));
        Observer.Observe('Lower', RunConfirm(1, 'prj-002'));
        Observer.Observe('Prefix', RunConfirm(1, 'PRJ'));
        Observer.Observe('NoRow', RunConfirm(1, 'ZZZ'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('Lower', 'set=ok value=[PRJ-002] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: KeyCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_Filtered()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Inside', RunConfirm(2, 'PRJ-001'));
        Observer.Observe('InsideLower', RunConfirm(2, 'prj-001'));
        Observer.Observe('PrefixInside', RunConfirm(2, 'PRJ-00'));
        Observer.Observe('OutsideExact', RunConfirm(2, 'XYZ'));
        Observer.Observe('OutsideLower', RunConfirm(2, 'xyz'));
        Observer.Observe('OutsidePrefix', RunConfirm(2, 'XY'));
        Observer.Observe('NoRow', RunConfirm(2, 'ZZZ'));
        Observer.Observe('Empty', RunConfirm(2, ''));
        Observer.Expect('Inside', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('InsideLower', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('PrefixInside', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('OutsideExact', 'set=ok value=[XYZ] validated=0 readback=[]');
        Observer.Expect('OutsideLower', 'set=ok value=[xyz] validated=0 readback=[]');
        Observer.Expect('OutsidePrefix', 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''XY'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_NonKey()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunConfirm(3, ''));
        Observer.Observe('Exact', RunConfirm(3, 'Shared'));
        Observer.Observe('NoRow', RunConfirm(3, 'ZZZ'));
        Observer.Expect('Empty', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_IntegerKey()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunConfirm(4, ''));
        Observer.Observe('Exact', RunConfirm(4, '5'));
        Observer.Observe('Prefix', RunConfirm(4, '1'));
        Observer.Observe('NoRow', RunConfirm(4, '9'));
        Observer.Observe('LeadZero', RunConfirm(4, '05'));
        Observer.Observe('Letters', RunConfirm(4, 'a'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('LeadZero', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''05'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Letters', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''A'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_CaptionML()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunConfirm(5, ''));
        Observer.Observe('Exact', RunConfirm(5, 'ML1'));
        Observer.Observe('Lower', RunConfirm(5, 'ml1'));
        Observer.Observe('Prefix', RunConfirm(5, 'ML'));
        Observer.Observe('NoRow', RunConfirm(5, 'ZZZ'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('Lower', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    procedure OpenConfirm_Project()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', OpenConfirm(''));
        Observer.Observe('Exact', OpenConfirm('PRJ-001'));
        Observer.Observe('PrefixTwo', OpenConfirm('PRJ'));
        Observer.Observe('NoRow', OpenConfirm('ZZZ'));
        Observer.Observe('Blank', OpenConfirm('  '));
        Observer.Expect('Empty', 'set=ok value=[] validated=1');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('PrefixTwo', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_Held()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Prefix', RunHeldConfirm(0, 'HELD', 'PRJ'));
        Observer.Observe('Exact', RunHeldConfirm(0, 'HELD', 'PRJ-001'));
        Observer.Observe('NoRow', RunHeldConfirm(0, 'HELD', 'ZZZ'));
        Observer.Observe('Empty', RunHeldConfirm(0, 'HELD', ''));
        Observer.Observe('KeyPrefix', RunHeldConfirm(1, 'HELD', 'PRJ'));
        Observer.Observe('KeyNoRow', RunHeldConfirm(1, 'HELD', 'ZZZ'));
        Observer.Observe('FiltPrefix', RunHeldConfirm(2, 'HELD', 'PRJ-00'));
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('Empty', 'set=ok value=[] validated=1 readback=[]');
        Observer.Expect('KeyPrefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('KeyNoRow', 'set=E: Validation error for Field: KeyCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('FiltPrefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_Held2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('FiltNoRow', RunHeldConfirm(2, 'HELD', 'ZZZ'));
        Observer.Observe('NameExact', RunHeldConfirm(3, 'HELD', 'Shared'));
        Observer.Observe('SqlPrefix', RunHeldConfirm(4, 'HELD', '1'));
        Observer.Observe('SqlNoRow', RunHeldConfirm(4, 'HELD', '9'));
        Observer.Observe('CapPrefix', RunHeldConfirm(5, 'HELD', 'ML'));
        Observer.Observe('CapNoRow', RunHeldConfirm(5, 'HELD', 'ZZZ'));
        Observer.Observe('TFiltPrefix', RunHeldConfirm(6, 'HELD', 'PRJ-00'));
        Observer.Expect('FiltNoRow', 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('NameExact', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('SqlPrefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Expect('SqlNoRow', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('CapPrefix', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('CapNoRow', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('TFiltPrefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_Held3()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('TFiltNoRow', RunHeldConfirm(6, 'HELD', 'ZZZ'));
        Observer.Observe('CapsPrefix', RunHeldConfirm(7, 'HELD', 'CP'));
        Observer.Observe('CapsNoRow', RunHeldConfirm(7, 'HELD', 'ZZZ'));
        Observer.Observe('KeyMLPrefix', RunHeldConfirm(8, 'HELD', 'KM'));
        Observer.Observe('KeyMLNoRow', RunHeldConfirm(8, 'HELD', 'ZZZ'));
        Observer.Observe('ShortPrefix', RunHeldConfirm(9, 'HELD', 'PRJ'));
        Observer.Observe('ShortNoRow', RunHeldConfirm(9, 'HELD', 'ZZZ'));
        Observer.Expect('TFiltNoRow', 'set=E: Validation error for Field: TFiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('CapsPrefix', 'set=ok value=[CP1] validated=0 readback=[]');
        Observer.Expect('CapsNoRow', 'set=E: Validation error for Field: CapsCtl,  Message = ''The Book does not exist. Identification fields and values: Ident=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('KeyMLPrefix', 'set=ok value=[KM1] validated=0 readback=[]');
        Observer.Expect('KeyMLNoRow', 'set=E: Validation error for Field: KeyMLCtl,  Message = ''The NB SVC KeyML does not exist. Identification fields and values: Code ML=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('ShortPrefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('ShortNoRow', 'set=E: Validation error for Field: ShortCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_Held4()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('NumMLPrefix', RunHeldConfirm(10, 'HELD', '1'));
        Observer.Observe('NumMLNoRow', RunHeldConfirm(10, 'HELD', '9'));
        Observer.Expect('NumMLPrefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Expect('NumMLNoRow', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_HeldMore()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('PadLead', RunHeldConfirm(0, 'HELD', ' PRJ-001'));
        Observer.Observe('PadPrefix', RunHeldConfirm(0, 'HELD', ' PRJ'));
        Observer.Observe('PadNoRow', RunHeldConfirm(0, 'HELD', ' ZZZ'));
        Observer.Observe('Blank', RunHeldConfirm(0, 'HELD', '  '));
        Observer.Observe('SpaceOne', RunHeldConfirm(0, 'HELD', ' '));
        Observer.Observe('Lower', RunHeldConfirm(0, 'HELD', 'prj-001'));
        Observer.Observe('TFiltLower', RunHeldConfirm(6, 'HELD', 'prj-001'));
        Observer.Expect('PadLead', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('PadPrefix', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''PRJ'''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('PadNoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('SpaceOne', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('Lower', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('TFiltLower', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_HeldMore2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('SqlPadLead', RunHeldConfirm(4, 'HELD', ' 5'));
        Observer.Observe('SqlBlank', RunHeldConfirm(4, 'HELD', '  '));
        Observer.Observe('CapPadLead', RunHeldConfirm(5, 'HELD', ' ML1'));
        Observer.Observe('ShortKeyLonger', RunHeldConfirm(9, 'HELD', 'LONGK'));
        Observer.Observe('ShortTypedLonger', RunHeldConfirm(9, 'HELD', 'PRJ-0012345'));
        Observer.Expect('SqlPadLead', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('SqlBlank', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code='''''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('CapPadLead', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('ShortKeyLonger', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 12, but it must be less than or equal to 10 characters. Value: LONGKEY-0001'' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('ShortTypedLonger', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 11, but it must be less than or equal to 10 characters. Value: PRJ-0012345'' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_HeldInt()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('ProjExact', RunIntHeldConfirm(0, 1234));
        Observer.Observe('ProjPrefix', RunIntHeldConfirm(0, 12));
        Observer.Observe('ProjNoRow', RunIntHeldConfirm(0, 99));
        Observer.Observe('SqlPrefix', RunIntHeldConfirm(4, 1));
        Observer.Expect('ProjExact', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('ProjPrefix', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('ProjNoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''99'''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('SqlPrefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_HeldKey()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Prefix', RunHeldConfirm(0, 'ABC', 'PRJ'));
        Observer.Observe('NoRow', RunHeldConfirm(0, 'ABC', 'ZZZ'));
        Observer.Observe('Same', RunHeldConfirm(0, 'ABC', 'ABC'));
        Observer.Observe('Lower', RunHeldConfirm(0, 'ABC', 'abc'));
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[ABC] validated=0 readback=[ABC]');
        Observer.Expect('Same', 'set=ok value=[ABC] validated=1 readback=[ABC]');
        Observer.Expect('Lower', 'set=ok value=[ABC] validated=2 readback=[ABC]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_TextFilter()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Inside', RunConfirm(6, 'PRJ-001'));
        Observer.Observe('InsideLower', RunConfirm(6, 'prj-001'));
        Observer.Observe('PrefixInside', RunConfirm(6, 'PRJ-00'));
        Observer.Observe('OutsideExact', RunConfirm(6, 'ABC'));
        Observer.Observe('OutsideLower', RunConfirm(6, 'abc'));
        Observer.Observe('OutsidePrefix', RunConfirm(6, 'AB'));
        Observer.Observe('NoRow', RunConfirm(6, 'ZZZ'));
        Observer.Expect('Inside', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('InsideLower', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('PrefixInside', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('OutsideExact', 'set=ok value=[ABC] validated=0 readback=[]');
        Observer.Expect('OutsideLower', 'set=ok value=[abc] validated=0 readback=[]');
        Observer.Expect('OutsidePrefix', 'set=E: Validation error for Field: TFiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''AB'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: TFiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_TextFilter2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunConfirm(6, ''));
        Observer.Observe('Blank', RunConfirm(6, '  '));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Blank', 'set=E: Validation error for Field: TFiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_IntegerValue()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('ProjExact', RunIntConfirm(0, 1234));
        Observer.Observe('ProjPrefix', RunIntConfirm(0, 12));
        Observer.Observe('ProjNoRow', RunIntConfirm(0, 99));
        Observer.Observe('SqlExact', RunIntConfirm(4, 5));
        Observer.Observe('SqlPrefix', RunIntConfirm(4, 1));
        Observer.Observe('SqlNoRow', RunIntConfirm(4, 9));
        Observer.Expect('ProjExact', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('ProjPrefix', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('ProjNoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''99'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('SqlExact', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('SqlPrefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Expect('SqlNoRow', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_Captions()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunConfirm(7, ''));
        Observer.Observe('Exact', RunConfirm(7, 'CP1'));
        Observer.Observe('Lower', RunConfirm(7, 'cp1'));
        Observer.Observe('Prefix', RunConfirm(7, 'CP'));
        Observer.Observe('NoRow', RunConfirm(7, 'ZZZ'));
        Observer.Observe('Blank', RunConfirm(7, '  '));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[CP1] validated=0 readback=[]');
        Observer.Expect('Lower', 'set=ok value=[CP1] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[CP1] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: CapsCtl,  Message = ''The Book does not exist. Identification fields and values: Ident=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Blank', 'set=E: Validation error for Field: CapsCtl,  Message = ''The Book does not exist. Identification fields and values: Ident='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_KeyCaptionML()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunConfirm(8, ''));
        Observer.Observe('Exact', RunConfirm(8, 'KM1'));
        Observer.Observe('Lower', RunConfirm(8, 'km1'));
        Observer.Observe('Prefix', RunConfirm(8, 'KM'));
        Observer.Observe('NoRow', RunConfirm(8, 'ZZZ'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[KM1] validated=0 readback=[]');
        Observer.Expect('Lower', 'set=ok value=[KM1] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[KM1] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: KeyMLCtl,  Message = ''The NB SVC KeyML does not exist. Identification fields and values: Code ML=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_ShortVar()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunConfirm(9, ''));
        Observer.Observe('Exact', RunConfirm(9, 'PRJ-001'));
        Observer.Observe('Prefix', RunConfirm(9, 'PRJ'));
        Observer.Observe('NoRow', RunConfirm(9, 'ZZZ'));
        Observer.Observe('TypedLonger', RunConfirm(9, 'PRJ-0012345'));
        Observer.Observe('TypedLongerExact', RunConfirm(9, 'LONGKEY-0001'));
        Observer.Observe('KeyLonger', RunConfirm(9, 'LONGK'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ShortCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('TypedLonger', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 11, but it must be less than or equal to 10 characters. Value: PRJ-0012345'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('TypedLongerExact', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 12, but it must be less than or equal to 10 characters. Value: LONGKEY-0001'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('KeyLonger', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 12, but it must be less than or equal to 10 characters. Value: LONGKEY-0001'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_ShortVar2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('TooLongForKey', RunConfirm(9, 'PRJ-001XXXXXXXXXXXXXXXXXXXXX'));
        Observer.Expect('TooLongForKey', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 28, but it must be less than or equal to 10 characters. Value: PRJ-001XXXXXXXXXXXXXXXXXXXXX'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_Spaces()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('KeyBlank', RunConfirm(1, '  '));
        Observer.Observe('KeySpaceOne', RunConfirm(1, ' '));
        Observer.Observe('FiltBlank', RunConfirm(2, '  '));
        Observer.Observe('FiltSpaceOne', RunConfirm(2, ' '));
        Observer.Observe('NameBlank', RunConfirm(3, '  '));
        Observer.Observe('NameSpaceOne', RunConfirm(3, ' '));
        Observer.Observe('SqlBlank', RunConfirm(4, '  '));
        Observer.Expect('KeyBlank', 'set=E: Validation error for Field: KeyCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('KeySpaceOne', 'set=E: Validation error for Field: KeyCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('FiltBlank', 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('FiltSpaceOne', 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NameBlank', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NameSpaceOne', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('SqlBlank', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_Spaces2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('SqlSpaceOne', RunConfirm(4, ' '));
        Observer.Observe('CapBlank', RunConfirm(5, '  '));
        Observer.Observe('CapSpaceOne', RunConfirm(5, ' '));
        Observer.Observe('KeyMLBlank', RunConfirm(8, '  '));
        Observer.Observe('NumMLBlank', RunConfirm(10, '  '));
        Observer.Observe('NumMLSpaceOne', RunConfirm(10, ' '));
        Observer.Expect('SqlSpaceOne', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('CapBlank', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('CapSpaceOne', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('KeyMLBlank', 'set=E: Validation error for Field: KeyMLCtl,  Message = ''The NB SVC KeyML does not exist. Identification fields and values: Code ML='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NumMLBlank', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NumMLSpaceOne', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_IntKeyPadded()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('PadLead', RunConfirm(4, ' 5'));
        Observer.Observe('PadTrail', RunConfirm(4, '5 '));
        Observer.Observe('PadBoth', RunConfirm(4, ' 5 '));
        Observer.Observe('PadNoRow', RunConfirm(4, ' 9'));
        Observer.Observe('PadPrefix', RunConfirm(4, ' 1'));
        Observer.Observe('PadLeadZero', RunConfirm(4, ' 05'));
        Observer.Expect('PadLead', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('PadTrail', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('PadBoth', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('PadNoRow', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadPrefix', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''1'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadLeadZero', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''05'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_CaptionMLPadded()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('PadLead', RunConfirm(5, ' ML1'));
        Observer.Observe('PadTrail', RunConfirm(5, 'ML1 '));
        Observer.Observe('PadNoRow', RunConfirm(5, ' ZZZ'));
        Observer.Observe('PadPrefix', RunConfirm(5, ' ML'));
        Observer.Expect('PadLead', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('PadTrail', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('PadNoRow', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadPrefix', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code=''ML'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_PaddedShapes()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('KeyPadLead', RunConfirm(1, ' PRJ-001'));
        Observer.Observe('FiltPadLead', RunConfirm(2, ' PRJ-001'));
        Observer.Observe('TFiltPadLead', RunConfirm(6, ' PRJ-001'));
        Observer.Observe('KeyMLPadLead', RunConfirm(8, ' KM1'));
        Observer.Expect('KeyPadLead', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('FiltPadLead', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('TFiltPadLead', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('KeyMLPadLead', 'set=ok value=[KM1] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_IntKeyCaptionML()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunConfirm(10, ''));
        Observer.Observe('Exact', RunConfirm(10, '5'));
        Observer.Observe('Prefix', RunConfirm(10, '1'));
        Observer.Observe('NoRow', RunConfirm(10, '9'));
        Observer.Observe('LeadZero', RunConfirm(10, '05'));
        Observer.Observe('Letters', RunConfirm(10, 'a'));
        Observer.Observe('PadLead', RunConfirm(10, ' 5'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('LeadZero', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code=''05'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Letters', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code=''A'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadLead', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure Confirm_ReadOnly()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Exact', RunConfirm(11, 'PRJ-001'));
        Observer.Observe('Prefix', RunConfirm(11, 'PRJ'));
        Observer.Observe('NoRow', RunConfirm(11, 'ZZZ'));
        Observer.Observe('Empty', RunConfirm(11, ''));
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: RoCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    procedure OpenConfirm_View()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', OpenModeConfirm(1, 0, ''));
        Observer.Observe('Exact', OpenModeConfirm(1, 0, 'PRJ-001'));
        Observer.Observe('Prefix', OpenModeConfirm(1, 0, 'PRJ'));
        Observer.Observe('NoRow', OpenModeConfirm(1, 0, 'ZZZ'));
        Observer.Observe('Blank', OpenModeConfirm(1, 0, '  '));
        Observer.Expect('Empty', 'set=ok value=[] validated=1');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0');
        Observer.Verify();
    end;

    [Test]
    procedure OpenConfirm_New()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', OpenModeConfirm(2, 0, ''));
        Observer.Observe('Exact', OpenModeConfirm(2, 0, 'PRJ-001'));
        Observer.Observe('Prefix', OpenModeConfirm(2, 0, 'PRJ'));
        Observer.Observe('NoRow', OpenModeConfirm(2, 0, 'ZZZ'));
        Observer.Observe('Blank', OpenModeConfirm(2, 0, '  '));
        Observer.Expect('Empty', 'set=ok value=[] validated=1');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0');
        Observer.Verify();
    end;

    [Test]
    procedure OpenConfirm_NewHeld()
    var
        Observer: Codeunit "Probe Observer";
    begin
        HeldOn := true;
        HeldText := 'HELD';
        Observer.Observe('Prefix', OpenModeConfirm(2, 0, 'PRJ'));
        HeldOn := true;
        HeldText := 'HELD';
        Observer.Observe('NoRow', OpenModeConfirm(2, 0, 'ZZZ'));
        HeldOn := true;
        HeldText := 'HELD';
        Observer.Observe('Empty', OpenModeConfirm(2, 0, ''));
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0');
        Observer.Expect('Empty', 'set=ok value=[] validated=1');
        Observer.Verify();
    end;

    [Test]
    procedure OpenConfirm_ReadOnly()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('EditExact', OpenModeConfirm(0, 11, 'PRJ-001'));
        Observer.Observe('EditNoRow', OpenModeConfirm(0, 11, 'ZZZ'));
        Observer.Observe('ViewExact', OpenModeConfirm(1, 11, 'PRJ-001'));
        Observer.Expect('EditExact', 'set=ok value=[PRJ-001] validated=0');
        Observer.Expect('EditNoRow', 'set=E: Validation error for Field: RoCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0');
        Observer.Expect('ViewExact', 'set=ok value=[PRJ-001] validated=0');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PConfirm')]
    procedure RunConfirm_Page()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Exact', RunPageConfirm(0, 'PRJ-001'));
        Observer.Observe('Prefix', RunPageConfirm(0, 'PRJ'));
        Observer.Observe('NoRow', RunPageConfirm(0, 'ZZZ'));
        Observer.Observe('Blank', RunPageConfirm(0, '  '));
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure TryStandard(var TP: TestPage "NB SVC Standard")
    begin
        if UseInt then begin
            case Ctl of
                0:
                    TP.ProjectCtl.SetValue(TypedInt);
                4:
                    TP.SqlCtl.SetValue(TypedInt);
            end;
            exit;
        end;
        case Ctl of
            0:
                TP.ProjectCtl.SetValue(Typed);
            1:
                TP.KeyCtl.SetValue(Typed);
            2:
                TP.FiltCtl.SetValue(Typed);
            3:
                TP.NameCtl.SetValue(Typed);
            4:
                TP.SqlCtl.SetValue(Typed);
            5:
                TP.CapCtl.SetValue(Typed);
            6:
                TP.TFiltCtl.SetValue(Typed);
            7:
                TP.CapsCtl.SetValue(Typed);
            8:
                TP.KeyMLCtl.SetValue(Typed);
            9:
                TP.ShortCtl.SetValue(Typed);
            10:
                TP.NumMLCtl.SetValue(Typed);
            11:
                TP.RoCtl.SetValue(Typed);
        end;
    end;

    local procedure ReadStandard(var TP: TestPage "NB SVC Standard"): Text
    begin
        case Ctl of
            0:
                exit(TP.ProjectCtl.Value());
            1:
                exit(TP.KeyCtl.Value());
            2:
                exit(TP.FiltCtl.Value());
            3:
                exit(TP.NameCtl.Value());
            4:
                exit(TP.SqlCtl.Value());
            5:
                exit(TP.CapCtl.Value());
            6:
                exit(TP.TFiltCtl.Value());
            7:
                exit(TP.CapsCtl.Value());
            8:
                exit(TP.KeyMLCtl.Value());
            9:
                exit(TP.ShortCtl.Value());
            10:
                exit(TP.NumMLCtl.Value());
            11:
                exit(TP.RoCtl.Value());
        end;
    end;

    [ModalPageHandler]
    procedure HStandard(var TP: TestPage "NB SVC Standard")
    begin
        ClearLastError();
        Seen := 'set=' + Outcome(TryStandard(TP)) + ' value=[' + ReadStandard(TP) + '] validated=' + TP.ValidatedCtl.Value();
        TP.OK().Invoke();
    end;

    [PageHandler]
    procedure PStandard(var TP: TestPage "NB SVC Standard")
    begin
        ClearLastError();
        Seen := 'set=' + Outcome(TryStandard(TP)) + ' value=[' + ReadStandard(TP) + '] validated=' + TP.ValidatedCtl.Value();
        TP.Close();
    end;

    local procedure RunStandard(Control: Integer; Entry: Text): Text
    var
        Dlg: Page "NB SVC Standard";
    begin
        Seed();
        Ctl := Control;
        Typed := Entry;
        Seen := '';
        if HeldOn then
            Dlg.SetHeld(Control, HeldText);
        HeldOn := false;
        Dlg.RunModal();
        exit(Seen + ' readback=[' + Dlg.ReadBack() + ']');
    end;

    local procedure RunHeldStandard(Control: Integer; Held: Text; Entry: Text): Text
    begin
        HeldOn := true;
        HeldText := Held;
        exit(RunStandard(Control, Entry));
    end;

    local procedure RunIntStandard(Control: Integer; Entry: Integer): Text
    var
        Result: Text;
    begin
        UseInt := true;
        TypedInt := Entry;
        Result := RunStandard(Control, '');
        UseInt := false;
        exit(Result);
    end;

    local procedure RunIntHeldStandard(Control: Integer; Entry: Integer): Text
    begin
        HeldOn := true;
        HeldText := 'HELD';
        exit(RunIntStandard(Control, Entry));
    end;

    local procedure RunPageStandard(Control: Integer; Entry: Text): Text
    var
        Dlg: Page "NB SVC Standard";
    begin
        Seed();
        Ctl := Control;
        Typed := Entry;
        Seen := '';
        Dlg.Run();
        exit(Seen);
    end;

    local procedure OpenStandard(Entry: Text): Text
    begin
        exit(OpenModeStandard(0, 0, Entry));
    end;

    // Mode 0 OpenEdit, 1 OpenView, 2 OpenNew.
    local procedure OpenModeStandard(Mode: Integer; Control: Integer; Entry: Text): Text
    var
        TP: TestPage "NB SVC Standard";
        Box: Codeunit "NB SVC Held";
    begin
        Seed();
        Ctl := Control;
        Typed := Entry;
        if HeldOn then
            Box.Arm(Control, HeldText);
        HeldOn := false;
        case Mode of
            0:
                TP.OpenEdit();
            1:
                TP.OpenView();
            2:
                TP.OpenNew();
        end;
        ClearLastError();
        Seen := 'set=' + Outcome(TryStandard(TP)) + ' value=[' + ReadStandard(TP) + '] validated=' + TP.ValidatedCtl.Value();
        TP.Close();
        exit(Seen);
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_Project()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunStandard(0, ''));
        Observer.Observe('Exact', RunStandard(0, 'PRJ-001'));
        Observer.Observe('OtherCase', RunStandard(0, 'prj-001'));
        Observer.Observe('PrefixTwo', RunStandard(0, 'PRJ'));
        Observer.Observe('PrefixOne', RunStandard(0, 'PRJ-00'));
        Observer.Observe('NoRow', RunStandard(0, 'ZZZ'));
        Observer.Observe('NumExact', RunStandard(0, '1234'));
        Observer.Observe('NumPrefix', RunStandard(0, '12'));
        Observer.Observe('NumNoRow', RunStandard(0, '99'));
        Observer.Expect('Empty', 'set=ok value=[] validated=1 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('OtherCase', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('PrefixTwo', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('PrefixOne', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NumExact', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('NumPrefix', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('NumNoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''99'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_Project2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Padded', RunStandard(0, 'PRJ-001 '));
        Observer.Observe('TooLong', RunStandard(0, 'PRJ-001XXXXXXXXXXXXXXXXXXXXX'));
        Observer.Observe('Blank', RunStandard(0, '  '));
        Observer.Observe('SpaceOne', RunStandard(0, ' '));
        Observer.Observe('PadLead', RunStandard(0, ' PRJ-001'));
        Observer.Observe('PadTrail2', RunStandard(0, 'PRJ-001  '));
        Observer.Observe('PadLeadPrefix', RunStandard(0, ' PRJ'));
        Observer.Observe('PadTrailPrefix', RunStandard(0, 'PRJ '));
        Observer.Observe('PadNoRow', RunStandard(0, ' ZZZ'));
        Observer.Expect('Padded', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('TooLong', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The length of the string is 28, but it must be less than or equal to 20 characters. Value: PRJ-001XXXXXXXXXXXXXXXXXXXXX'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('SpaceOne', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadLead', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('PadTrail2', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('PadLeadPrefix', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''PRJ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadTrailPrefix', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''PRJ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadNoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_KeyField()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunStandard(1, ''));
        Observer.Observe('Exact', RunStandard(1, 'PRJ-001'));
        Observer.Observe('Lower', RunStandard(1, 'prj-002'));
        Observer.Observe('Prefix', RunStandard(1, 'PRJ'));
        Observer.Observe('NoRow', RunStandard(1, 'ZZZ'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('Lower', 'set=ok value=[PRJ-002] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: KeyCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_Filtered()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Inside', RunStandard(2, 'PRJ-001'));
        Observer.Observe('InsideLower', RunStandard(2, 'prj-001'));
        Observer.Observe('PrefixInside', RunStandard(2, 'PRJ-00'));
        Observer.Observe('OutsideExact', RunStandard(2, 'XYZ'));
        Observer.Observe('OutsideLower', RunStandard(2, 'xyz'));
        Observer.Observe('OutsidePrefix', RunStandard(2, 'XY'));
        Observer.Observe('NoRow', RunStandard(2, 'ZZZ'));
        Observer.Observe('Empty', RunStandard(2, ''));
        Observer.Expect('Inside', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('InsideLower', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('PrefixInside', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('OutsideExact', 'set=ok value=[XYZ] validated=0 readback=[]');
        Observer.Expect('OutsideLower', 'set=ok value=[xyz] validated=0 readback=[]');
        Observer.Expect('OutsidePrefix', 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''XY'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_NonKey()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunStandard(3, ''));
        Observer.Observe('Exact', RunStandard(3, 'Shared'));
        Observer.Observe('NoRow', RunStandard(3, 'ZZZ'));
        Observer.Expect('Empty', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_IntegerKey()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunStandard(4, ''));
        Observer.Observe('Exact', RunStandard(4, '5'));
        Observer.Observe('Prefix', RunStandard(4, '1'));
        Observer.Observe('NoRow', RunStandard(4, '9'));
        Observer.Observe('LeadZero', RunStandard(4, '05'));
        Observer.Observe('Letters', RunStandard(4, 'a'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('LeadZero', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''05'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Letters', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''A'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_CaptionML()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunStandard(5, ''));
        Observer.Observe('Exact', RunStandard(5, 'ML1'));
        Observer.Observe('Lower', RunStandard(5, 'ml1'));
        Observer.Observe('Prefix', RunStandard(5, 'ML'));
        Observer.Observe('NoRow', RunStandard(5, 'ZZZ'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('Lower', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    procedure OpenStandard_Project()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', OpenStandard(''));
        Observer.Observe('Exact', OpenStandard('PRJ-001'));
        Observer.Observe('PrefixTwo', OpenStandard('PRJ'));
        Observer.Observe('NoRow', OpenStandard('ZZZ'));
        Observer.Observe('Blank', OpenStandard('  '));
        Observer.Expect('Empty', 'set=ok value=[] validated=1');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('PrefixTwo', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_Held()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Prefix', RunHeldStandard(0, 'HELD', 'PRJ'));
        Observer.Observe('Exact', RunHeldStandard(0, 'HELD', 'PRJ-001'));
        Observer.Observe('NoRow', RunHeldStandard(0, 'HELD', 'ZZZ'));
        Observer.Observe('Empty', RunHeldStandard(0, 'HELD', ''));
        Observer.Observe('KeyPrefix', RunHeldStandard(1, 'HELD', 'PRJ'));
        Observer.Observe('KeyNoRow', RunHeldStandard(1, 'HELD', 'ZZZ'));
        Observer.Observe('FiltPrefix', RunHeldStandard(2, 'HELD', 'PRJ-00'));
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('Empty', 'set=ok value=[] validated=1 readback=[]');
        Observer.Expect('KeyPrefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('KeyNoRow', 'set=E: Validation error for Field: KeyCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('FiltPrefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_Held2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('FiltNoRow', RunHeldStandard(2, 'HELD', 'ZZZ'));
        Observer.Observe('NameExact', RunHeldStandard(3, 'HELD', 'Shared'));
        Observer.Observe('SqlPrefix', RunHeldStandard(4, 'HELD', '1'));
        Observer.Observe('SqlNoRow', RunHeldStandard(4, 'HELD', '9'));
        Observer.Observe('CapPrefix', RunHeldStandard(5, 'HELD', 'ML'));
        Observer.Observe('CapNoRow', RunHeldStandard(5, 'HELD', 'ZZZ'));
        Observer.Observe('TFiltPrefix', RunHeldStandard(6, 'HELD', 'PRJ-00'));
        Observer.Expect('FiltNoRow', 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('NameExact', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('SqlPrefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Expect('SqlNoRow', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('CapPrefix', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('CapNoRow', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('TFiltPrefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_Held3()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('TFiltNoRow', RunHeldStandard(6, 'HELD', 'ZZZ'));
        Observer.Observe('CapsPrefix', RunHeldStandard(7, 'HELD', 'CP'));
        Observer.Observe('CapsNoRow', RunHeldStandard(7, 'HELD', 'ZZZ'));
        Observer.Observe('KeyMLPrefix', RunHeldStandard(8, 'HELD', 'KM'));
        Observer.Observe('KeyMLNoRow', RunHeldStandard(8, 'HELD', 'ZZZ'));
        Observer.Observe('ShortPrefix', RunHeldStandard(9, 'HELD', 'PRJ'));
        Observer.Observe('ShortNoRow', RunHeldStandard(9, 'HELD', 'ZZZ'));
        Observer.Expect('TFiltNoRow', 'set=E: Validation error for Field: TFiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('CapsPrefix', 'set=ok value=[CP1] validated=0 readback=[]');
        Observer.Expect('CapsNoRow', 'set=E: Validation error for Field: CapsCtl,  Message = ''The Book does not exist. Identification fields and values: Ident=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('KeyMLPrefix', 'set=ok value=[KM1] validated=0 readback=[]');
        Observer.Expect('KeyMLNoRow', 'set=E: Validation error for Field: KeyMLCtl,  Message = ''The NB SVC KeyML does not exist. Identification fields and values: Code ML=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('ShortPrefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('ShortNoRow', 'set=E: Validation error for Field: ShortCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_Held4()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('NumMLPrefix', RunHeldStandard(10, 'HELD', '1'));
        Observer.Observe('NumMLNoRow', RunHeldStandard(10, 'HELD', '9'));
        Observer.Expect('NumMLPrefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Expect('NumMLNoRow', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_HeldMore()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('PadLead', RunHeldStandard(0, 'HELD', ' PRJ-001'));
        Observer.Observe('PadPrefix', RunHeldStandard(0, 'HELD', ' PRJ'));
        Observer.Observe('PadNoRow', RunHeldStandard(0, 'HELD', ' ZZZ'));
        Observer.Observe('Blank', RunHeldStandard(0, 'HELD', '  '));
        Observer.Observe('SpaceOne', RunHeldStandard(0, 'HELD', ' '));
        Observer.Observe('Lower', RunHeldStandard(0, 'HELD', 'prj-001'));
        Observer.Observe('TFiltLower', RunHeldStandard(6, 'HELD', 'prj-001'));
        Observer.Expect('PadLead', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('PadPrefix', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''PRJ'''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('PadNoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('SpaceOne', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('Lower', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('TFiltLower', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_HeldMore2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('SqlPadLead', RunHeldStandard(4, 'HELD', ' 5'));
        Observer.Observe('SqlBlank', RunHeldStandard(4, 'HELD', '  '));
        Observer.Observe('CapPadLead', RunHeldStandard(5, 'HELD', ' ML1'));
        Observer.Observe('ShortKeyLonger', RunHeldStandard(9, 'HELD', 'LONGK'));
        Observer.Observe('ShortTypedLonger', RunHeldStandard(9, 'HELD', 'PRJ-0012345'));
        Observer.Expect('SqlPadLead', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('SqlBlank', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code='''''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('CapPadLead', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('ShortKeyLonger', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 12, but it must be less than or equal to 10 characters. Value: LONGKEY-0001'' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('ShortTypedLonger', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 11, but it must be less than or equal to 10 characters. Value: PRJ-0012345'' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_HeldInt()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('ProjExact', RunIntHeldStandard(0, 1234));
        Observer.Observe('ProjPrefix', RunIntHeldStandard(0, 12));
        Observer.Observe('ProjNoRow', RunIntHeldStandard(0, 99));
        Observer.Observe('SqlPrefix', RunIntHeldStandard(4, 1));
        Observer.Expect('ProjExact', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('ProjPrefix', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('ProjNoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''99'''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('SqlPrefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_HeldKey()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Prefix', RunHeldStandard(0, 'ABC', 'PRJ'));
        Observer.Observe('NoRow', RunHeldStandard(0, 'ABC', 'ZZZ'));
        Observer.Observe('Same', RunHeldStandard(0, 'ABC', 'ABC'));
        Observer.Observe('Lower', RunHeldStandard(0, 'ABC', 'abc'));
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[ABC] validated=0 readback=[ABC]');
        Observer.Expect('Same', 'set=ok value=[ABC] validated=1 readback=[ABC]');
        Observer.Expect('Lower', 'set=ok value=[ABC] validated=2 readback=[ABC]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_TextFilter()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Inside', RunStandard(6, 'PRJ-001'));
        Observer.Observe('InsideLower', RunStandard(6, 'prj-001'));
        Observer.Observe('PrefixInside', RunStandard(6, 'PRJ-00'));
        Observer.Observe('OutsideExact', RunStandard(6, 'ABC'));
        Observer.Observe('OutsideLower', RunStandard(6, 'abc'));
        Observer.Observe('OutsidePrefix', RunStandard(6, 'AB'));
        Observer.Observe('NoRow', RunStandard(6, 'ZZZ'));
        Observer.Expect('Inside', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('InsideLower', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('PrefixInside', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('OutsideExact', 'set=ok value=[ABC] validated=0 readback=[]');
        Observer.Expect('OutsideLower', 'set=ok value=[abc] validated=0 readback=[]');
        Observer.Expect('OutsidePrefix', 'set=E: Validation error for Field: TFiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''AB'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: TFiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_TextFilter2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunStandard(6, ''));
        Observer.Observe('Blank', RunStandard(6, '  '));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Blank', 'set=E: Validation error for Field: TFiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_IntegerValue()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('ProjExact', RunIntStandard(0, 1234));
        Observer.Observe('ProjPrefix', RunIntStandard(0, 12));
        Observer.Observe('ProjNoRow', RunIntStandard(0, 99));
        Observer.Observe('SqlExact', RunIntStandard(4, 5));
        Observer.Observe('SqlPrefix', RunIntStandard(4, 1));
        Observer.Observe('SqlNoRow', RunIntStandard(4, 9));
        Observer.Expect('ProjExact', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('ProjPrefix', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('ProjNoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''99'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('SqlExact', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('SqlPrefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Expect('SqlNoRow', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_Captions()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunStandard(7, ''));
        Observer.Observe('Exact', RunStandard(7, 'CP1'));
        Observer.Observe('Lower', RunStandard(7, 'cp1'));
        Observer.Observe('Prefix', RunStandard(7, 'CP'));
        Observer.Observe('NoRow', RunStandard(7, 'ZZZ'));
        Observer.Observe('Blank', RunStandard(7, '  '));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[CP1] validated=0 readback=[]');
        Observer.Expect('Lower', 'set=ok value=[CP1] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[CP1] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: CapsCtl,  Message = ''The Book does not exist. Identification fields and values: Ident=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Blank', 'set=E: Validation error for Field: CapsCtl,  Message = ''The Book does not exist. Identification fields and values: Ident='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_KeyCaptionML()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunStandard(8, ''));
        Observer.Observe('Exact', RunStandard(8, 'KM1'));
        Observer.Observe('Lower', RunStandard(8, 'km1'));
        Observer.Observe('Prefix', RunStandard(8, 'KM'));
        Observer.Observe('NoRow', RunStandard(8, 'ZZZ'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[KM1] validated=0 readback=[]');
        Observer.Expect('Lower', 'set=ok value=[KM1] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[KM1] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: KeyMLCtl,  Message = ''The NB SVC KeyML does not exist. Identification fields and values: Code ML=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_ShortVar()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunStandard(9, ''));
        Observer.Observe('Exact', RunStandard(9, 'PRJ-001'));
        Observer.Observe('Prefix', RunStandard(9, 'PRJ'));
        Observer.Observe('NoRow', RunStandard(9, 'ZZZ'));
        Observer.Observe('TypedLonger', RunStandard(9, 'PRJ-0012345'));
        Observer.Observe('TypedLongerExact', RunStandard(9, 'LONGKEY-0001'));
        Observer.Observe('KeyLonger', RunStandard(9, 'LONGK'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ShortCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('TypedLonger', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 11, but it must be less than or equal to 10 characters. Value: PRJ-0012345'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('TypedLongerExact', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 12, but it must be less than or equal to 10 characters. Value: LONGKEY-0001'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('KeyLonger', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 12, but it must be less than or equal to 10 characters. Value: LONGKEY-0001'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_ShortVar2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('TooLongForKey', RunStandard(9, 'PRJ-001XXXXXXXXXXXXXXXXXXXXX'));
        Observer.Expect('TooLongForKey', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 28, but it must be less than or equal to 10 characters. Value: PRJ-001XXXXXXXXXXXXXXXXXXXXX'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_Spaces()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('KeyBlank', RunStandard(1, '  '));
        Observer.Observe('KeySpaceOne', RunStandard(1, ' '));
        Observer.Observe('FiltBlank', RunStandard(2, '  '));
        Observer.Observe('FiltSpaceOne', RunStandard(2, ' '));
        Observer.Observe('NameBlank', RunStandard(3, '  '));
        Observer.Observe('NameSpaceOne', RunStandard(3, ' '));
        Observer.Observe('SqlBlank', RunStandard(4, '  '));
        Observer.Expect('KeyBlank', 'set=E: Validation error for Field: KeyCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('KeySpaceOne', 'set=E: Validation error for Field: KeyCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('FiltBlank', 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('FiltSpaceOne', 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NameBlank', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NameSpaceOne', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('SqlBlank', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_Spaces2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('SqlSpaceOne', RunStandard(4, ' '));
        Observer.Observe('CapBlank', RunStandard(5, '  '));
        Observer.Observe('CapSpaceOne', RunStandard(5, ' '));
        Observer.Observe('KeyMLBlank', RunStandard(8, '  '));
        Observer.Observe('NumMLBlank', RunStandard(10, '  '));
        Observer.Observe('NumMLSpaceOne', RunStandard(10, ' '));
        Observer.Expect('SqlSpaceOne', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('CapBlank', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('CapSpaceOne', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('KeyMLBlank', 'set=E: Validation error for Field: KeyMLCtl,  Message = ''The NB SVC KeyML does not exist. Identification fields and values: Code ML='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NumMLBlank', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NumMLSpaceOne', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_IntKeyPadded()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('PadLead', RunStandard(4, ' 5'));
        Observer.Observe('PadTrail', RunStandard(4, '5 '));
        Observer.Observe('PadBoth', RunStandard(4, ' 5 '));
        Observer.Observe('PadNoRow', RunStandard(4, ' 9'));
        Observer.Observe('PadPrefix', RunStandard(4, ' 1'));
        Observer.Observe('PadLeadZero', RunStandard(4, ' 05'));
        Observer.Expect('PadLead', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('PadTrail', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('PadBoth', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('PadNoRow', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadPrefix', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''1'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadLeadZero', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''05'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_CaptionMLPadded()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('PadLead', RunStandard(5, ' ML1'));
        Observer.Observe('PadTrail', RunStandard(5, 'ML1 '));
        Observer.Observe('PadNoRow', RunStandard(5, ' ZZZ'));
        Observer.Observe('PadPrefix', RunStandard(5, ' ML'));
        Observer.Expect('PadLead', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('PadTrail', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('PadNoRow', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadPrefix', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code=''ML'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_PaddedShapes()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('KeyPadLead', RunStandard(1, ' PRJ-001'));
        Observer.Observe('FiltPadLead', RunStandard(2, ' PRJ-001'));
        Observer.Observe('TFiltPadLead', RunStandard(6, ' PRJ-001'));
        Observer.Observe('KeyMLPadLead', RunStandard(8, ' KM1'));
        Observer.Expect('KeyPadLead', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('FiltPadLead', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('TFiltPadLead', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('KeyMLPadLead', 'set=ok value=[KM1] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_IntKeyCaptionML()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunStandard(10, ''));
        Observer.Observe('Exact', RunStandard(10, '5'));
        Observer.Observe('Prefix', RunStandard(10, '1'));
        Observer.Observe('NoRow', RunStandard(10, '9'));
        Observer.Observe('LeadZero', RunStandard(10, '05'));
        Observer.Observe('Letters', RunStandard(10, 'a'));
        Observer.Observe('PadLead', RunStandard(10, ' 5'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('LeadZero', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code=''05'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Letters', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code=''A'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadLead', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HStandard')]
    procedure Standard_ReadOnly()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Exact', RunStandard(11, 'PRJ-001'));
        Observer.Observe('Prefix', RunStandard(11, 'PRJ'));
        Observer.Observe('NoRow', RunStandard(11, 'ZZZ'));
        Observer.Observe('Empty', RunStandard(11, ''));
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: RoCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    procedure OpenStandard_View()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', OpenModeStandard(1, 0, ''));
        Observer.Observe('Exact', OpenModeStandard(1, 0, 'PRJ-001'));
        Observer.Observe('Prefix', OpenModeStandard(1, 0, 'PRJ'));
        Observer.Observe('NoRow', OpenModeStandard(1, 0, 'ZZZ'));
        Observer.Observe('Blank', OpenModeStandard(1, 0, '  '));
        Observer.Expect('Empty', 'set=ok value=[] validated=1');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0');
        Observer.Verify();
    end;

    [Test]
    procedure OpenStandard_New()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', OpenModeStandard(2, 0, ''));
        Observer.Observe('Exact', OpenModeStandard(2, 0, 'PRJ-001'));
        Observer.Observe('Prefix', OpenModeStandard(2, 0, 'PRJ'));
        Observer.Observe('NoRow', OpenModeStandard(2, 0, 'ZZZ'));
        Observer.Observe('Blank', OpenModeStandard(2, 0, '  '));
        Observer.Expect('Empty', 'set=ok value=[] validated=1');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0');
        Observer.Verify();
    end;

    [Test]
    procedure OpenStandard_NewHeld()
    var
        Observer: Codeunit "Probe Observer";
    begin
        HeldOn := true;
        HeldText := 'HELD';
        Observer.Observe('Prefix', OpenModeStandard(2, 0, 'PRJ'));
        HeldOn := true;
        HeldText := 'HELD';
        Observer.Observe('NoRow', OpenModeStandard(2, 0, 'ZZZ'));
        HeldOn := true;
        HeldText := 'HELD';
        Observer.Observe('Empty', OpenModeStandard(2, 0, ''));
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0');
        Observer.Expect('Empty', 'set=ok value=[] validated=1');
        Observer.Verify();
    end;

    [Test]
    procedure OpenStandard_ReadOnly()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('EditExact', OpenModeStandard(0, 11, 'PRJ-001'));
        Observer.Observe('EditNoRow', OpenModeStandard(0, 11, 'ZZZ'));
        Observer.Observe('ViewExact', OpenModeStandard(1, 11, 'PRJ-001'));
        Observer.Expect('EditExact', 'set=ok value=[PRJ-001] validated=0');
        Observer.Expect('EditNoRow', 'set=E: Validation error for Field: RoCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0');
        Observer.Expect('ViewExact', 'set=ok value=[PRJ-001] validated=0');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PStandard')]
    procedure RunStandard_Page()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Exact', RunPageStandard(0, 'PRJ-001'));
        Observer.Observe('Prefix', RunPageStandard(0, 'PRJ'));
        Observer.Observe('NoRow', RunPageStandard(0, 'ZZZ'));
        Observer.Observe('Blank', RunPageStandard(0, '  '));
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure TryNavigate(var TP: TestPage "NB SVC Navigate")
    begin
        if UseInt then begin
            case Ctl of
                0:
                    TP.ProjectCtl.SetValue(TypedInt);
                4:
                    TP.SqlCtl.SetValue(TypedInt);
            end;
            exit;
        end;
        case Ctl of
            0:
                TP.ProjectCtl.SetValue(Typed);
            1:
                TP.KeyCtl.SetValue(Typed);
            2:
                TP.FiltCtl.SetValue(Typed);
            3:
                TP.NameCtl.SetValue(Typed);
            4:
                TP.SqlCtl.SetValue(Typed);
            5:
                TP.CapCtl.SetValue(Typed);
            6:
                TP.TFiltCtl.SetValue(Typed);
            7:
                TP.CapsCtl.SetValue(Typed);
            8:
                TP.KeyMLCtl.SetValue(Typed);
            9:
                TP.ShortCtl.SetValue(Typed);
            10:
                TP.NumMLCtl.SetValue(Typed);
            11:
                TP.RoCtl.SetValue(Typed);
        end;
    end;

    local procedure ReadNavigate(var TP: TestPage "NB SVC Navigate"): Text
    begin
        case Ctl of
            0:
                exit(TP.ProjectCtl.Value());
            1:
                exit(TP.KeyCtl.Value());
            2:
                exit(TP.FiltCtl.Value());
            3:
                exit(TP.NameCtl.Value());
            4:
                exit(TP.SqlCtl.Value());
            5:
                exit(TP.CapCtl.Value());
            6:
                exit(TP.TFiltCtl.Value());
            7:
                exit(TP.CapsCtl.Value());
            8:
                exit(TP.KeyMLCtl.Value());
            9:
                exit(TP.ShortCtl.Value());
            10:
                exit(TP.NumMLCtl.Value());
            11:
                exit(TP.RoCtl.Value());
        end;
    end;

    [ModalPageHandler]
    procedure HNavigate(var TP: TestPage "NB SVC Navigate")
    begin
        ClearLastError();
        Seen := 'set=' + Outcome(TryNavigate(TP)) + ' value=[' + ReadNavigate(TP) + '] validated=' + TP.ValidatedCtl.Value();
        
    end;

    [PageHandler]
    procedure PNavigate(var TP: TestPage "NB SVC Navigate")
    begin
        ClearLastError();
        Seen := 'set=' + Outcome(TryNavigate(TP)) + ' value=[' + ReadNavigate(TP) + '] validated=' + TP.ValidatedCtl.Value();
        TP.Close();
    end;

    local procedure RunNavigate(Control: Integer; Entry: Text): Text
    var
        Dlg: Page "NB SVC Navigate";
    begin
        Seed();
        Ctl := Control;
        Typed := Entry;
        Seen := '';
        if HeldOn then
            Dlg.SetHeld(Control, HeldText);
        HeldOn := false;
        Dlg.RunModal();
        exit(Seen + ' readback=[' + Dlg.ReadBack() + ']');
    end;

    local procedure RunHeldNavigate(Control: Integer; Held: Text; Entry: Text): Text
    begin
        HeldOn := true;
        HeldText := Held;
        exit(RunNavigate(Control, Entry));
    end;

    local procedure RunIntNavigate(Control: Integer; Entry: Integer): Text
    var
        Result: Text;
    begin
        UseInt := true;
        TypedInt := Entry;
        Result := RunNavigate(Control, '');
        UseInt := false;
        exit(Result);
    end;

    local procedure RunIntHeldNavigate(Control: Integer; Entry: Integer): Text
    begin
        HeldOn := true;
        HeldText := 'HELD';
        exit(RunIntNavigate(Control, Entry));
    end;

    local procedure RunPageNavigate(Control: Integer; Entry: Text): Text
    var
        Dlg: Page "NB SVC Navigate";
    begin
        Seed();
        Ctl := Control;
        Typed := Entry;
        Seen := '';
        Dlg.Run();
        exit(Seen);
    end;

    local procedure OpenNavigate(Entry: Text): Text
    begin
        exit(OpenModeNavigate(0, 0, Entry));
    end;

    // Mode 0 OpenEdit, 1 OpenView, 2 OpenNew.
    local procedure OpenModeNavigate(Mode: Integer; Control: Integer; Entry: Text): Text
    var
        TP: TestPage "NB SVC Navigate";
        Box: Codeunit "NB SVC Held";
    begin
        Seed();
        Ctl := Control;
        Typed := Entry;
        if HeldOn then
            Box.Arm(Control, HeldText);
        HeldOn := false;
        case Mode of
            0:
                TP.OpenEdit();
            1:
                TP.OpenView();
            2:
                TP.OpenNew();
        end;
        ClearLastError();
        Seen := 'set=' + Outcome(TryNavigate(TP)) + ' value=[' + ReadNavigate(TP) + '] validated=' + TP.ValidatedCtl.Value();
        TP.Close();
        exit(Seen);
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_Project()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunNavigate(0, ''));
        Observer.Observe('Exact', RunNavigate(0, 'PRJ-001'));
        Observer.Observe('OtherCase', RunNavigate(0, 'prj-001'));
        Observer.Observe('PrefixTwo', RunNavigate(0, 'PRJ'));
        Observer.Observe('PrefixOne', RunNavigate(0, 'PRJ-00'));
        Observer.Observe('NoRow', RunNavigate(0, 'ZZZ'));
        Observer.Observe('NumExact', RunNavigate(0, '1234'));
        Observer.Observe('NumPrefix', RunNavigate(0, '12'));
        Observer.Observe('NumNoRow', RunNavigate(0, '99'));
        Observer.Expect('Empty', 'set=ok value=[] validated=1 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('OtherCase', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('PrefixTwo', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('PrefixOne', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NumExact', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('NumPrefix', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('NumNoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''99'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_Project2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Padded', RunNavigate(0, 'PRJ-001 '));
        Observer.Observe('TooLong', RunNavigate(0, 'PRJ-001XXXXXXXXXXXXXXXXXXXXX'));
        Observer.Observe('Blank', RunNavigate(0, '  '));
        Observer.Observe('SpaceOne', RunNavigate(0, ' '));
        Observer.Observe('PadLead', RunNavigate(0, ' PRJ-001'));
        Observer.Observe('PadTrail2', RunNavigate(0, 'PRJ-001  '));
        Observer.Observe('PadLeadPrefix', RunNavigate(0, ' PRJ'));
        Observer.Observe('PadTrailPrefix', RunNavigate(0, 'PRJ '));
        Observer.Observe('PadNoRow', RunNavigate(0, ' ZZZ'));
        Observer.Expect('Padded', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('TooLong', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The length of the string is 28, but it must be less than or equal to 20 characters. Value: PRJ-001XXXXXXXXXXXXXXXXXXXXX'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('SpaceOne', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadLead', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('PadTrail2', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('PadLeadPrefix', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''PRJ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadTrailPrefix', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''PRJ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadNoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_KeyField()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunNavigate(1, ''));
        Observer.Observe('Exact', RunNavigate(1, 'PRJ-001'));
        Observer.Observe('Lower', RunNavigate(1, 'prj-002'));
        Observer.Observe('Prefix', RunNavigate(1, 'PRJ'));
        Observer.Observe('NoRow', RunNavigate(1, 'ZZZ'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('Lower', 'set=ok value=[PRJ-002] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: KeyCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_Filtered()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Inside', RunNavigate(2, 'PRJ-001'));
        Observer.Observe('InsideLower', RunNavigate(2, 'prj-001'));
        Observer.Observe('PrefixInside', RunNavigate(2, 'PRJ-00'));
        Observer.Observe('OutsideExact', RunNavigate(2, 'XYZ'));
        Observer.Observe('OutsideLower', RunNavigate(2, 'xyz'));
        Observer.Observe('OutsidePrefix', RunNavigate(2, 'XY'));
        Observer.Observe('NoRow', RunNavigate(2, 'ZZZ'));
        Observer.Observe('Empty', RunNavigate(2, ''));
        Observer.Expect('Inside', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('InsideLower', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('PrefixInside', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('OutsideExact', 'set=ok value=[XYZ] validated=0 readback=[]');
        Observer.Expect('OutsideLower', 'set=ok value=[xyz] validated=0 readback=[]');
        Observer.Expect('OutsidePrefix', 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''XY'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_NonKey()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunNavigate(3, ''));
        Observer.Observe('Exact', RunNavigate(3, 'Shared'));
        Observer.Observe('NoRow', RunNavigate(3, 'ZZZ'));
        Observer.Expect('Empty', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_IntegerKey()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunNavigate(4, ''));
        Observer.Observe('Exact', RunNavigate(4, '5'));
        Observer.Observe('Prefix', RunNavigate(4, '1'));
        Observer.Observe('NoRow', RunNavigate(4, '9'));
        Observer.Observe('LeadZero', RunNavigate(4, '05'));
        Observer.Observe('Letters', RunNavigate(4, 'a'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('LeadZero', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''05'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Letters', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''A'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_CaptionML()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunNavigate(5, ''));
        Observer.Observe('Exact', RunNavigate(5, 'ML1'));
        Observer.Observe('Lower', RunNavigate(5, 'ml1'));
        Observer.Observe('Prefix', RunNavigate(5, 'ML'));
        Observer.Observe('NoRow', RunNavigate(5, 'ZZZ'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('Lower', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    procedure OpenNavigate_Project()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', OpenNavigate(''));
        Observer.Observe('Exact', OpenNavigate('PRJ-001'));
        Observer.Observe('PrefixTwo', OpenNavigate('PRJ'));
        Observer.Observe('NoRow', OpenNavigate('ZZZ'));
        Observer.Observe('Blank', OpenNavigate('  '));
        Observer.Expect('Empty', 'set=ok value=[] validated=1');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('PrefixTwo', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_Held()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Prefix', RunHeldNavigate(0, 'HELD', 'PRJ'));
        Observer.Observe('Exact', RunHeldNavigate(0, 'HELD', 'PRJ-001'));
        Observer.Observe('NoRow', RunHeldNavigate(0, 'HELD', 'ZZZ'));
        Observer.Observe('Empty', RunHeldNavigate(0, 'HELD', ''));
        Observer.Observe('KeyPrefix', RunHeldNavigate(1, 'HELD', 'PRJ'));
        Observer.Observe('KeyNoRow', RunHeldNavigate(1, 'HELD', 'ZZZ'));
        Observer.Observe('FiltPrefix', RunHeldNavigate(2, 'HELD', 'PRJ-00'));
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('Empty', 'set=ok value=[] validated=1 readback=[]');
        Observer.Expect('KeyPrefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('KeyNoRow', 'set=E: Validation error for Field: KeyCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('FiltPrefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_Held2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('FiltNoRow', RunHeldNavigate(2, 'HELD', 'ZZZ'));
        Observer.Observe('NameExact', RunHeldNavigate(3, 'HELD', 'Shared'));
        Observer.Observe('SqlPrefix', RunHeldNavigate(4, 'HELD', '1'));
        Observer.Observe('SqlNoRow', RunHeldNavigate(4, 'HELD', '9'));
        Observer.Observe('CapPrefix', RunHeldNavigate(5, 'HELD', 'ML'));
        Observer.Observe('CapNoRow', RunHeldNavigate(5, 'HELD', 'ZZZ'));
        Observer.Observe('TFiltPrefix', RunHeldNavigate(6, 'HELD', 'PRJ-00'));
        Observer.Expect('FiltNoRow', 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('NameExact', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('SqlPrefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Expect('SqlNoRow', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('CapPrefix', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('CapNoRow', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('TFiltPrefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_Held3()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('TFiltNoRow', RunHeldNavigate(6, 'HELD', 'ZZZ'));
        Observer.Observe('CapsPrefix', RunHeldNavigate(7, 'HELD', 'CP'));
        Observer.Observe('CapsNoRow', RunHeldNavigate(7, 'HELD', 'ZZZ'));
        Observer.Observe('KeyMLPrefix', RunHeldNavigate(8, 'HELD', 'KM'));
        Observer.Observe('KeyMLNoRow', RunHeldNavigate(8, 'HELD', 'ZZZ'));
        Observer.Observe('ShortPrefix', RunHeldNavigate(9, 'HELD', 'PRJ'));
        Observer.Observe('ShortNoRow', RunHeldNavigate(9, 'HELD', 'ZZZ'));
        Observer.Expect('TFiltNoRow', 'set=E: Validation error for Field: TFiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('CapsPrefix', 'set=ok value=[CP1] validated=0 readback=[]');
        Observer.Expect('CapsNoRow', 'set=E: Validation error for Field: CapsCtl,  Message = ''The Book does not exist. Identification fields and values: Ident=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('KeyMLPrefix', 'set=ok value=[KM1] validated=0 readback=[]');
        Observer.Expect('KeyMLNoRow', 'set=E: Validation error for Field: KeyMLCtl,  Message = ''The NB SVC KeyML does not exist. Identification fields and values: Code ML=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('ShortPrefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('ShortNoRow', 'set=E: Validation error for Field: ShortCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_Held4()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('NumMLPrefix', RunHeldNavigate(10, 'HELD', '1'));
        Observer.Observe('NumMLNoRow', RunHeldNavigate(10, 'HELD', '9'));
        Observer.Expect('NumMLPrefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Expect('NumMLNoRow', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_HeldMore()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('PadLead', RunHeldNavigate(0, 'HELD', ' PRJ-001'));
        Observer.Observe('PadPrefix', RunHeldNavigate(0, 'HELD', ' PRJ'));
        Observer.Observe('PadNoRow', RunHeldNavigate(0, 'HELD', ' ZZZ'));
        Observer.Observe('Blank', RunHeldNavigate(0, 'HELD', '  '));
        Observer.Observe('SpaceOne', RunHeldNavigate(0, 'HELD', ' '));
        Observer.Observe('Lower', RunHeldNavigate(0, 'HELD', 'prj-001'));
        Observer.Observe('TFiltLower', RunHeldNavigate(6, 'HELD', 'prj-001'));
        Observer.Expect('PadLead', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('PadPrefix', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''PRJ'''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('PadNoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('SpaceOne', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('Lower', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('TFiltLower', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_HeldMore2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('SqlPadLead', RunHeldNavigate(4, 'HELD', ' 5'));
        Observer.Observe('SqlBlank', RunHeldNavigate(4, 'HELD', '  '));
        Observer.Observe('CapPadLead', RunHeldNavigate(5, 'HELD', ' ML1'));
        Observer.Observe('ShortKeyLonger', RunHeldNavigate(9, 'HELD', 'LONGK'));
        Observer.Observe('ShortTypedLonger', RunHeldNavigate(9, 'HELD', 'PRJ-0012345'));
        Observer.Expect('SqlPadLead', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('SqlBlank', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code='''''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('CapPadLead', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('ShortKeyLonger', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 12, but it must be less than or equal to 10 characters. Value: LONGKEY-0001'' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('ShortTypedLonger', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 11, but it must be less than or equal to 10 characters. Value: PRJ-0012345'' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_HeldInt()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('ProjExact', RunIntHeldNavigate(0, 1234));
        Observer.Observe('ProjPrefix', RunIntHeldNavigate(0, 12));
        Observer.Observe('ProjNoRow', RunIntHeldNavigate(0, 99));
        Observer.Observe('SqlPrefix', RunIntHeldNavigate(4, 1));
        Observer.Expect('ProjExact', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('ProjPrefix', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('ProjNoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''99'''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('SqlPrefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_HeldKey()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Prefix', RunHeldNavigate(0, 'ABC', 'PRJ'));
        Observer.Observe('NoRow', RunHeldNavigate(0, 'ABC', 'ZZZ'));
        Observer.Observe('Same', RunHeldNavigate(0, 'ABC', 'ABC'));
        Observer.Observe('Lower', RunHeldNavigate(0, 'ABC', 'abc'));
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[ABC] validated=0 readback=[ABC]');
        Observer.Expect('Same', 'set=ok value=[ABC] validated=1 readback=[ABC]');
        Observer.Expect('Lower', 'set=ok value=[ABC] validated=2 readback=[ABC]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_TextFilter()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Inside', RunNavigate(6, 'PRJ-001'));
        Observer.Observe('InsideLower', RunNavigate(6, 'prj-001'));
        Observer.Observe('PrefixInside', RunNavigate(6, 'PRJ-00'));
        Observer.Observe('OutsideExact', RunNavigate(6, 'ABC'));
        Observer.Observe('OutsideLower', RunNavigate(6, 'abc'));
        Observer.Observe('OutsidePrefix', RunNavigate(6, 'AB'));
        Observer.Observe('NoRow', RunNavigate(6, 'ZZZ'));
        Observer.Expect('Inside', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('InsideLower', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('PrefixInside', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('OutsideExact', 'set=ok value=[ABC] validated=0 readback=[]');
        Observer.Expect('OutsideLower', 'set=ok value=[abc] validated=0 readback=[]');
        Observer.Expect('OutsidePrefix', 'set=E: Validation error for Field: TFiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''AB'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: TFiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_TextFilter2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunNavigate(6, ''));
        Observer.Observe('Blank', RunNavigate(6, '  '));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Blank', 'set=E: Validation error for Field: TFiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_IntegerValue()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('ProjExact', RunIntNavigate(0, 1234));
        Observer.Observe('ProjPrefix', RunIntNavigate(0, 12));
        Observer.Observe('ProjNoRow', RunIntNavigate(0, 99));
        Observer.Observe('SqlExact', RunIntNavigate(4, 5));
        Observer.Observe('SqlPrefix', RunIntNavigate(4, 1));
        Observer.Observe('SqlNoRow', RunIntNavigate(4, 9));
        Observer.Expect('ProjExact', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('ProjPrefix', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('ProjNoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''99'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('SqlExact', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('SqlPrefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Expect('SqlNoRow', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_Captions()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunNavigate(7, ''));
        Observer.Observe('Exact', RunNavigate(7, 'CP1'));
        Observer.Observe('Lower', RunNavigate(7, 'cp1'));
        Observer.Observe('Prefix', RunNavigate(7, 'CP'));
        Observer.Observe('NoRow', RunNavigate(7, 'ZZZ'));
        Observer.Observe('Blank', RunNavigate(7, '  '));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[CP1] validated=0 readback=[]');
        Observer.Expect('Lower', 'set=ok value=[CP1] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[CP1] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: CapsCtl,  Message = ''The Book does not exist. Identification fields and values: Ident=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Blank', 'set=E: Validation error for Field: CapsCtl,  Message = ''The Book does not exist. Identification fields and values: Ident='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_KeyCaptionML()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunNavigate(8, ''));
        Observer.Observe('Exact', RunNavigate(8, 'KM1'));
        Observer.Observe('Lower', RunNavigate(8, 'km1'));
        Observer.Observe('Prefix', RunNavigate(8, 'KM'));
        Observer.Observe('NoRow', RunNavigate(8, 'ZZZ'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[KM1] validated=0 readback=[]');
        Observer.Expect('Lower', 'set=ok value=[KM1] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[KM1] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: KeyMLCtl,  Message = ''The NB SVC KeyML does not exist. Identification fields and values: Code ML=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_ShortVar()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunNavigate(9, ''));
        Observer.Observe('Exact', RunNavigate(9, 'PRJ-001'));
        Observer.Observe('Prefix', RunNavigate(9, 'PRJ'));
        Observer.Observe('NoRow', RunNavigate(9, 'ZZZ'));
        Observer.Observe('TypedLonger', RunNavigate(9, 'PRJ-0012345'));
        Observer.Observe('TypedLongerExact', RunNavigate(9, 'LONGKEY-0001'));
        Observer.Observe('KeyLonger', RunNavigate(9, 'LONGK'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ShortCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('TypedLonger', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 11, but it must be less than or equal to 10 characters. Value: PRJ-0012345'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('TypedLongerExact', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 12, but it must be less than or equal to 10 characters. Value: LONGKEY-0001'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('KeyLonger', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 12, but it must be less than or equal to 10 characters. Value: LONGKEY-0001'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_ShortVar2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('TooLongForKey', RunNavigate(9, 'PRJ-001XXXXXXXXXXXXXXXXXXXXX'));
        Observer.Expect('TooLongForKey', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 28, but it must be less than or equal to 10 characters. Value: PRJ-001XXXXXXXXXXXXXXXXXXXXX'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_Spaces()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('KeyBlank', RunNavigate(1, '  '));
        Observer.Observe('KeySpaceOne', RunNavigate(1, ' '));
        Observer.Observe('FiltBlank', RunNavigate(2, '  '));
        Observer.Observe('FiltSpaceOne', RunNavigate(2, ' '));
        Observer.Observe('NameBlank', RunNavigate(3, '  '));
        Observer.Observe('NameSpaceOne', RunNavigate(3, ' '));
        Observer.Observe('SqlBlank', RunNavigate(4, '  '));
        Observer.Expect('KeyBlank', 'set=E: Validation error for Field: KeyCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('KeySpaceOne', 'set=E: Validation error for Field: KeyCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('FiltBlank', 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('FiltSpaceOne', 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NameBlank', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NameSpaceOne', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('SqlBlank', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_Spaces2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('SqlSpaceOne', RunNavigate(4, ' '));
        Observer.Observe('CapBlank', RunNavigate(5, '  '));
        Observer.Observe('CapSpaceOne', RunNavigate(5, ' '));
        Observer.Observe('KeyMLBlank', RunNavigate(8, '  '));
        Observer.Observe('NumMLBlank', RunNavigate(10, '  '));
        Observer.Observe('NumMLSpaceOne', RunNavigate(10, ' '));
        Observer.Expect('SqlSpaceOne', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('CapBlank', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('CapSpaceOne', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('KeyMLBlank', 'set=E: Validation error for Field: KeyMLCtl,  Message = ''The NB SVC KeyML does not exist. Identification fields and values: Code ML='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NumMLBlank', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NumMLSpaceOne', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_IntKeyPadded()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('PadLead', RunNavigate(4, ' 5'));
        Observer.Observe('PadTrail', RunNavigate(4, '5 '));
        Observer.Observe('PadBoth', RunNavigate(4, ' 5 '));
        Observer.Observe('PadNoRow', RunNavigate(4, ' 9'));
        Observer.Observe('PadPrefix', RunNavigate(4, ' 1'));
        Observer.Observe('PadLeadZero', RunNavigate(4, ' 05'));
        Observer.Expect('PadLead', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('PadTrail', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('PadBoth', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('PadNoRow', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadPrefix', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''1'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadLeadZero', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''05'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_CaptionMLPadded()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('PadLead', RunNavigate(5, ' ML1'));
        Observer.Observe('PadTrail', RunNavigate(5, 'ML1 '));
        Observer.Observe('PadNoRow', RunNavigate(5, ' ZZZ'));
        Observer.Observe('PadPrefix', RunNavigate(5, ' ML'));
        Observer.Expect('PadLead', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('PadTrail', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('PadNoRow', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadPrefix', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code=''ML'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_PaddedShapes()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('KeyPadLead', RunNavigate(1, ' PRJ-001'));
        Observer.Observe('FiltPadLead', RunNavigate(2, ' PRJ-001'));
        Observer.Observe('TFiltPadLead', RunNavigate(6, ' PRJ-001'));
        Observer.Observe('KeyMLPadLead', RunNavigate(8, ' KM1'));
        Observer.Expect('KeyPadLead', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('FiltPadLead', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('TFiltPadLead', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('KeyMLPadLead', 'set=ok value=[KM1] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_IntKeyCaptionML()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunNavigate(10, ''));
        Observer.Observe('Exact', RunNavigate(10, '5'));
        Observer.Observe('Prefix', RunNavigate(10, '1'));
        Observer.Observe('NoRow', RunNavigate(10, '9'));
        Observer.Observe('LeadZero', RunNavigate(10, '05'));
        Observer.Observe('Letters', RunNavigate(10, 'a'));
        Observer.Observe('PadLead', RunNavigate(10, ' 5'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('LeadZero', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code=''05'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Letters', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code=''A'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadLead', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HNavigate')]
    procedure Navigate_ReadOnly()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Exact', RunNavigate(11, 'PRJ-001'));
        Observer.Observe('Prefix', RunNavigate(11, 'PRJ'));
        Observer.Observe('NoRow', RunNavigate(11, 'ZZZ'));
        Observer.Observe('Empty', RunNavigate(11, ''));
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: RoCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    procedure OpenNavigate_View()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', OpenModeNavigate(1, 0, ''));
        Observer.Observe('Exact', OpenModeNavigate(1, 0, 'PRJ-001'));
        Observer.Observe('Prefix', OpenModeNavigate(1, 0, 'PRJ'));
        Observer.Observe('NoRow', OpenModeNavigate(1, 0, 'ZZZ'));
        Observer.Observe('Blank', OpenModeNavigate(1, 0, '  '));
        Observer.Expect('Empty', 'set=ok value=[] validated=1');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0');
        Observer.Verify();
    end;

    [Test]
    procedure OpenNavigate_New()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', OpenModeNavigate(2, 0, ''));
        Observer.Observe('Exact', OpenModeNavigate(2, 0, 'PRJ-001'));
        Observer.Observe('Prefix', OpenModeNavigate(2, 0, 'PRJ'));
        Observer.Observe('NoRow', OpenModeNavigate(2, 0, 'ZZZ'));
        Observer.Observe('Blank', OpenModeNavigate(2, 0, '  '));
        Observer.Expect('Empty', 'set=ok value=[] validated=1');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0');
        Observer.Verify();
    end;

    [Test]
    procedure OpenNavigate_NewHeld()
    var
        Observer: Codeunit "Probe Observer";
    begin
        HeldOn := true;
        HeldText := 'HELD';
        Observer.Observe('Prefix', OpenModeNavigate(2, 0, 'PRJ'));
        HeldOn := true;
        HeldText := 'HELD';
        Observer.Observe('NoRow', OpenModeNavigate(2, 0, 'ZZZ'));
        HeldOn := true;
        HeldText := 'HELD';
        Observer.Observe('Empty', OpenModeNavigate(2, 0, ''));
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0');
        Observer.Expect('Empty', 'set=ok value=[] validated=1');
        Observer.Verify();
    end;

    [Test]
    procedure OpenNavigate_ReadOnly()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('EditExact', OpenModeNavigate(0, 11, 'PRJ-001'));
        Observer.Observe('EditNoRow', OpenModeNavigate(0, 11, 'ZZZ'));
        Observer.Observe('ViewExact', OpenModeNavigate(1, 11, 'PRJ-001'));
        Observer.Expect('EditExact', 'set=ok value=[PRJ-001] validated=0');
        Observer.Expect('EditNoRow', 'set=E: Validation error for Field: RoCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0');
        Observer.Expect('ViewExact', 'set=ok value=[PRJ-001] validated=0');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PNavigate')]
    procedure RunNavigate_Page()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Exact', RunPageNavigate(0, 'PRJ-001'));
        Observer.Observe('Prefix', RunPageNavigate(0, 'PRJ'));
        Observer.Observe('NoRow', RunPageNavigate(0, 'ZZZ'));
        Observer.Observe('Blank', RunPageNavigate(0, '  '));
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure TryOpenNewCard(var TP: TestPage "NB SVC Card")
    begin
        TP.OpenNew();
    end;

    [TryFunction]
    local procedure TryCard(var TP: TestPage "NB SVC Card")
    begin
        if UseInt then begin
            case Ctl of
                0:
                    TP.ProjectCtl.SetValue(TypedInt);
                4:
                    TP.SqlCtl.SetValue(TypedInt);
            end;
            exit;
        end;
        case Ctl of
            0:
                TP.ProjectCtl.SetValue(Typed);
            1:
                TP.KeyCtl.SetValue(Typed);
            2:
                TP.FiltCtl.SetValue(Typed);
            3:
                TP.NameCtl.SetValue(Typed);
            4:
                TP.SqlCtl.SetValue(Typed);
            5:
                TP.CapCtl.SetValue(Typed);
            6:
                TP.TFiltCtl.SetValue(Typed);
            7:
                TP.CapsCtl.SetValue(Typed);
            8:
                TP.KeyMLCtl.SetValue(Typed);
            9:
                TP.ShortCtl.SetValue(Typed);
            10:
                TP.NumMLCtl.SetValue(Typed);
            11:
                TP.RoCtl.SetValue(Typed);
        end;
    end;

    local procedure ReadCard(var TP: TestPage "NB SVC Card"): Text
    begin
        case Ctl of
            0:
                exit(TP.ProjectCtl.Value());
            1:
                exit(TP.KeyCtl.Value());
            2:
                exit(TP.FiltCtl.Value());
            3:
                exit(TP.NameCtl.Value());
            4:
                exit(TP.SqlCtl.Value());
            5:
                exit(TP.CapCtl.Value());
            6:
                exit(TP.TFiltCtl.Value());
            7:
                exit(TP.CapsCtl.Value());
            8:
                exit(TP.KeyMLCtl.Value());
            9:
                exit(TP.ShortCtl.Value());
            10:
                exit(TP.NumMLCtl.Value());
            11:
                exit(TP.RoCtl.Value());
        end;
    end;

    [ModalPageHandler]
    procedure HCard(var TP: TestPage "NB SVC Card")
    begin
        ClearLastError();
        Seen := 'set=' + Outcome(TryCard(TP)) + ' value=[' + ReadCard(TP) + '] validated=' + TP.ValidatedCtl.Value();
        TP.OK().Invoke();
    end;

    [PageHandler]
    procedure PCard(var TP: TestPage "NB SVC Card")
    begin
        ClearLastError();
        Seen := 'set=' + Outcome(TryCard(TP)) + ' value=[' + ReadCard(TP) + '] validated=' + TP.ValidatedCtl.Value();
        TP.Close();
    end;

    local procedure RunCard(Control: Integer; Entry: Text): Text
    var
        Dlg: Page "NB SVC Card";
    begin
        Seed();
        Ctl := Control;
        Typed := Entry;
        Seen := '';
        if HeldOn then
            Dlg.SetHeld(Control, HeldText);
        HeldOn := false;
        Dlg.RunModal();
        exit(Seen + ' readback=[' + Dlg.ReadBack() + ']');
    end;

    local procedure RunHeldCard(Control: Integer; Held: Text; Entry: Text): Text
    begin
        HeldOn := true;
        HeldText := Held;
        exit(RunCard(Control, Entry));
    end;

    local procedure RunIntCard(Control: Integer; Entry: Integer): Text
    var
        Result: Text;
    begin
        UseInt := true;
        TypedInt := Entry;
        Result := RunCard(Control, '');
        UseInt := false;
        exit(Result);
    end;

    local procedure RunIntHeldCard(Control: Integer; Entry: Integer): Text
    begin
        HeldOn := true;
        HeldText := 'HELD';
        exit(RunIntCard(Control, Entry));
    end;

    local procedure RunPageCard(Control: Integer; Entry: Text): Text
    var
        Dlg: Page "NB SVC Card";
    begin
        Seed();
        Ctl := Control;
        Typed := Entry;
        Seen := '';
        Dlg.Run();
        exit(Seen);
    end;

    local procedure OpenCard(Entry: Text): Text
    begin
        exit(OpenModeCard(0, 0, Entry));
    end;

    // Mode 0 OpenEdit, 1 OpenView, 2 OpenNew.
    local procedure OpenModeCard(Mode: Integer; Control: Integer; Entry: Text): Text
    var
        TP: TestPage "NB SVC Card";
        Box: Codeunit "NB SVC Held";
    begin
        Seed();
        Ctl := Control;
        Typed := Entry;
        if HeldOn then
            Box.Arm(Control, HeldText);
        HeldOn := false;
        case Mode of
            0:
                TP.OpenEdit();
            1:
                TP.OpenView();
            2:
                begin
                    ClearLastError();
                    if not TryOpenNewCard(TP) then
                        exit('open=E: ' + GetLastErrorText() + ' | ' + GetLastErrorCode());
                end;
        end;
        ClearLastError();
        Seen := 'set=' + Outcome(TryCard(TP)) + ' value=[' + ReadCard(TP) + '] validated=' + TP.ValidatedCtl.Value();
        TP.Close();
        exit(Seen);
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_Project()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunCard(0, ''));
        Observer.Observe('Exact', RunCard(0, 'PRJ-001'));
        Observer.Observe('OtherCase', RunCard(0, 'prj-001'));
        Observer.Observe('PrefixTwo', RunCard(0, 'PRJ'));
        Observer.Observe('PrefixOne', RunCard(0, 'PRJ-00'));
        Observer.Observe('NoRow', RunCard(0, 'ZZZ'));
        Observer.Observe('NumExact', RunCard(0, '1234'));
        Observer.Observe('NumPrefix', RunCard(0, '12'));
        Observer.Observe('NumNoRow', RunCard(0, '99'));
        Observer.Expect('Empty', 'set=ok value=[] validated=1 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('OtherCase', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('PrefixTwo', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('PrefixOne', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NumExact', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('NumPrefix', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('NumNoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''99'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_Project2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Padded', RunCard(0, 'PRJ-001 '));
        Observer.Observe('TooLong', RunCard(0, 'PRJ-001XXXXXXXXXXXXXXXXXXXXX'));
        Observer.Observe('Blank', RunCard(0, '  '));
        Observer.Observe('SpaceOne', RunCard(0, ' '));
        Observer.Observe('PadLead', RunCard(0, ' PRJ-001'));
        Observer.Observe('PadTrail2', RunCard(0, 'PRJ-001  '));
        Observer.Observe('PadLeadPrefix', RunCard(0, ' PRJ'));
        Observer.Observe('PadTrailPrefix', RunCard(0, 'PRJ '));
        Observer.Observe('PadNoRow', RunCard(0, ' ZZZ'));
        Observer.Expect('Padded', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('TooLong', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The length of the string is 28, but it must be less than or equal to 20 characters. Value: PRJ-001XXXXXXXXXXXXXXXXXXXXX'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('SpaceOne', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadLead', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('PadTrail2', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('PadLeadPrefix', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''PRJ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadTrailPrefix', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''PRJ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadNoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_KeyField()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunCard(1, ''));
        Observer.Observe('Exact', RunCard(1, 'PRJ-001'));
        Observer.Observe('Lower', RunCard(1, 'prj-002'));
        Observer.Observe('Prefix', RunCard(1, 'PRJ'));
        Observer.Observe('NoRow', RunCard(1, 'ZZZ'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('Lower', 'set=ok value=[PRJ-002] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: KeyCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_Filtered()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Inside', RunCard(2, 'PRJ-001'));
        Observer.Observe('InsideLower', RunCard(2, 'prj-001'));
        Observer.Observe('PrefixInside', RunCard(2, 'PRJ-00'));
        Observer.Observe('OutsideExact', RunCard(2, 'XYZ'));
        Observer.Observe('OutsideLower', RunCard(2, 'xyz'));
        Observer.Observe('OutsidePrefix', RunCard(2, 'XY'));
        Observer.Observe('NoRow', RunCard(2, 'ZZZ'));
        Observer.Observe('Empty', RunCard(2, ''));
        Observer.Expect('Inside', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('InsideLower', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('PrefixInside', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('OutsideExact', 'set=ok value=[XYZ] validated=0 readback=[]');
        Observer.Expect('OutsideLower', 'set=ok value=[xyz] validated=0 readback=[]');
        Observer.Expect('OutsidePrefix', 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''XY'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_NonKey()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunCard(3, ''));
        Observer.Observe('Exact', RunCard(3, 'Shared'));
        Observer.Observe('NoRow', RunCard(3, 'ZZZ'));
        Observer.Expect('Empty', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_IntegerKey()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunCard(4, ''));
        Observer.Observe('Exact', RunCard(4, '5'));
        Observer.Observe('Prefix', RunCard(4, '1'));
        Observer.Observe('NoRow', RunCard(4, '9'));
        Observer.Observe('LeadZero', RunCard(4, '05'));
        Observer.Observe('Letters', RunCard(4, 'a'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('LeadZero', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''05'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Letters', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''A'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_CaptionML()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunCard(5, ''));
        Observer.Observe('Exact', RunCard(5, 'ML1'));
        Observer.Observe('Lower', RunCard(5, 'ml1'));
        Observer.Observe('Prefix', RunCard(5, 'ML'));
        Observer.Observe('NoRow', RunCard(5, 'ZZZ'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('Lower', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;


    [Test]
    procedure OpenCard_Project()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', OpenCard(''));
        Observer.Observe('Exact', OpenCard('PRJ-001'));
        Observer.Observe('PrefixTwo', OpenCard('PRJ'));
        Observer.Observe('NoRow', OpenCard('ZZZ'));
        Observer.Observe('Blank', OpenCard('  '));
        Observer.Expect('Empty', 'set=ok value=[] validated=1');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('PrefixTwo', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_Held()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Prefix', RunHeldCard(0, 'HELD', 'PRJ'));
        Observer.Observe('Exact', RunHeldCard(0, 'HELD', 'PRJ-001'));
        Observer.Observe('NoRow', RunHeldCard(0, 'HELD', 'ZZZ'));
        Observer.Observe('Empty', RunHeldCard(0, 'HELD', ''));
        Observer.Observe('KeyPrefix', RunHeldCard(1, 'HELD', 'PRJ'));
        Observer.Observe('KeyNoRow', RunHeldCard(1, 'HELD', 'ZZZ'));
        Observer.Observe('FiltPrefix', RunHeldCard(2, 'HELD', 'PRJ-00'));
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('Empty', 'set=ok value=[] validated=1 readback=[]');
        Observer.Expect('KeyPrefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('KeyNoRow', 'set=E: Validation error for Field: KeyCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('FiltPrefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_Held2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('FiltNoRow', RunHeldCard(2, 'HELD', 'ZZZ'));
        Observer.Observe('NameExact', RunHeldCard(3, 'HELD', 'Shared'));
        Observer.Observe('SqlPrefix', RunHeldCard(4, 'HELD', '1'));
        Observer.Observe('SqlNoRow', RunHeldCard(4, 'HELD', '9'));
        Observer.Observe('CapPrefix', RunHeldCard(5, 'HELD', 'ML'));
        Observer.Observe('CapNoRow', RunHeldCard(5, 'HELD', 'ZZZ'));
        Observer.Observe('TFiltPrefix', RunHeldCard(6, 'HELD', 'PRJ-00'));
        Observer.Expect('FiltNoRow', 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('NameExact', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('SqlPrefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Expect('SqlNoRow', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('CapPrefix', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('CapNoRow', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('TFiltPrefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_Held3()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('TFiltNoRow', RunHeldCard(6, 'HELD', 'ZZZ'));
        Observer.Observe('CapsPrefix', RunHeldCard(7, 'HELD', 'CP'));
        Observer.Observe('CapsNoRow', RunHeldCard(7, 'HELD', 'ZZZ'));
        Observer.Observe('KeyMLPrefix', RunHeldCard(8, 'HELD', 'KM'));
        Observer.Observe('KeyMLNoRow', RunHeldCard(8, 'HELD', 'ZZZ'));
        Observer.Observe('ShortPrefix', RunHeldCard(9, 'HELD', 'PRJ'));
        Observer.Observe('ShortNoRow', RunHeldCard(9, 'HELD', 'ZZZ'));
        Observer.Expect('TFiltNoRow', 'set=E: Validation error for Field: TFiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('CapsPrefix', 'set=ok value=[CP1] validated=0 readback=[]');
        Observer.Expect('CapsNoRow', 'set=E: Validation error for Field: CapsCtl,  Message = ''The Book does not exist. Identification fields and values: Ident=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('KeyMLPrefix', 'set=ok value=[KM1] validated=0 readback=[]');
        Observer.Expect('KeyMLNoRow', 'set=E: Validation error for Field: KeyMLCtl,  Message = ''The NB SVC KeyML does not exist. Identification fields and values: Code ML=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('ShortPrefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('ShortNoRow', 'set=E: Validation error for Field: ShortCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_Held4()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('NumMLPrefix', RunHeldCard(10, 'HELD', '1'));
        Observer.Observe('NumMLNoRow', RunHeldCard(10, 'HELD', '9'));
        Observer.Expect('NumMLPrefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Expect('NumMLNoRow', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_HeldMore()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('PadLead', RunHeldCard(0, 'HELD', ' PRJ-001'));
        Observer.Observe('PadPrefix', RunHeldCard(0, 'HELD', ' PRJ'));
        Observer.Observe('PadNoRow', RunHeldCard(0, 'HELD', ' ZZZ'));
        Observer.Observe('Blank', RunHeldCard(0, 'HELD', '  '));
        Observer.Observe('SpaceOne', RunHeldCard(0, 'HELD', ' '));
        Observer.Observe('Lower', RunHeldCard(0, 'HELD', 'prj-001'));
        Observer.Observe('TFiltLower', RunHeldCard(6, 'HELD', 'prj-001'));
        Observer.Expect('PadLead', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('PadPrefix', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''PRJ'''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('PadNoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('SpaceOne', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('Lower', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('TFiltLower', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_HeldMore2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('SqlPadLead', RunHeldCard(4, 'HELD', ' 5'));
        Observer.Observe('SqlBlank', RunHeldCard(4, 'HELD', '  '));
        Observer.Observe('CapPadLead', RunHeldCard(5, 'HELD', ' ML1'));
        Observer.Observe('ShortKeyLonger', RunHeldCard(9, 'HELD', 'LONGK'));
        Observer.Observe('ShortTypedLonger', RunHeldCard(9, 'HELD', 'PRJ-0012345'));
        Observer.Expect('SqlPadLead', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('SqlBlank', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code='''''' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('CapPadLead', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('ShortKeyLonger', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 12, but it must be less than or equal to 10 characters. Value: LONGKEY-0001'' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Expect('ShortTypedLonger', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 11, but it must be less than or equal to 10 characters. Value: PRJ-0012345'' | TestValidation value=[HELD] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_HeldInt()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('ProjExact', RunIntHeldCard(0, 1234));
        Observer.Observe('ProjPrefix', RunIntHeldCard(0, 12));
        Observer.Observe('ProjNoRow', RunIntHeldCard(0, 99));
        Observer.Observe('SqlPrefix', RunIntHeldCard(4, 1));
        Observer.Expect('ProjExact', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('ProjPrefix', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('ProjNoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''99'''' | TestValidation value=[HELD] validated=0 readback=[HELD]');
        Observer.Expect('SqlPrefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_HeldKey()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Prefix', RunHeldCard(0, 'ABC', 'PRJ'));
        Observer.Observe('NoRow', RunHeldCard(0, 'ABC', 'ZZZ'));
        Observer.Observe('Same', RunHeldCard(0, 'ABC', 'ABC'));
        Observer.Observe('Lower', RunHeldCard(0, 'ABC', 'abc'));
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1 readback=[PRJ-001]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[ABC] validated=0 readback=[ABC]');
        Observer.Expect('Same', 'set=ok value=[ABC] validated=1 readback=[ABC]');
        Observer.Expect('Lower', 'set=ok value=[ABC] validated=2 readback=[ABC]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_TextFilter()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Inside', RunCard(6, 'PRJ-001'));
        Observer.Observe('InsideLower', RunCard(6, 'prj-001'));
        Observer.Observe('PrefixInside', RunCard(6, 'PRJ-00'));
        Observer.Observe('OutsideExact', RunCard(6, 'ABC'));
        Observer.Observe('OutsideLower', RunCard(6, 'abc'));
        Observer.Observe('OutsidePrefix', RunCard(6, 'AB'));
        Observer.Observe('NoRow', RunCard(6, 'ZZZ'));
        Observer.Expect('Inside', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('InsideLower', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('PrefixInside', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('OutsideExact', 'set=ok value=[ABC] validated=0 readback=[]');
        Observer.Expect('OutsideLower', 'set=ok value=[abc] validated=0 readback=[]');
        Observer.Expect('OutsidePrefix', 'set=E: Validation error for Field: TFiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''AB'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: TFiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_TextFilter2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunCard(6, ''));
        Observer.Observe('Blank', RunCard(6, '  '));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Blank', 'set=E: Validation error for Field: TFiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_IntegerValue()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('ProjExact', RunIntCard(0, 1234));
        Observer.Observe('ProjPrefix', RunIntCard(0, 12));
        Observer.Observe('ProjNoRow', RunIntCard(0, 99));
        Observer.Observe('SqlExact', RunIntCard(4, 5));
        Observer.Observe('SqlPrefix', RunIntCard(4, 1));
        Observer.Observe('SqlNoRow', RunIntCard(4, 9));
        Observer.Expect('ProjExact', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('ProjPrefix', 'set=ok value=[1234] validated=1 readback=[1234]');
        Observer.Expect('ProjNoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''99'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('SqlExact', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('SqlPrefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Expect('SqlNoRow', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_Captions()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunCard(7, ''));
        Observer.Observe('Exact', RunCard(7, 'CP1'));
        Observer.Observe('Lower', RunCard(7, 'cp1'));
        Observer.Observe('Prefix', RunCard(7, 'CP'));
        Observer.Observe('NoRow', RunCard(7, 'ZZZ'));
        Observer.Observe('Blank', RunCard(7, '  '));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[CP1] validated=0 readback=[]');
        Observer.Expect('Lower', 'set=ok value=[CP1] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[CP1] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: CapsCtl,  Message = ''The Book does not exist. Identification fields and values: Ident=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Blank', 'set=E: Validation error for Field: CapsCtl,  Message = ''The Book does not exist. Identification fields and values: Ident='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_KeyCaptionML()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunCard(8, ''));
        Observer.Observe('Exact', RunCard(8, 'KM1'));
        Observer.Observe('Lower', RunCard(8, 'km1'));
        Observer.Observe('Prefix', RunCard(8, 'KM'));
        Observer.Observe('NoRow', RunCard(8, 'ZZZ'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[KM1] validated=0 readback=[]');
        Observer.Expect('Lower', 'set=ok value=[KM1] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[KM1] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: KeyMLCtl,  Message = ''The NB SVC KeyML does not exist. Identification fields and values: Code ML=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_ShortVar()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunCard(9, ''));
        Observer.Observe('Exact', RunCard(9, 'PRJ-001'));
        Observer.Observe('Prefix', RunCard(9, 'PRJ'));
        Observer.Observe('NoRow', RunCard(9, 'ZZZ'));
        Observer.Observe('TypedLonger', RunCard(9, 'PRJ-0012345'));
        Observer.Observe('TypedLongerExact', RunCard(9, 'LONGKEY-0001'));
        Observer.Observe('KeyLonger', RunCard(9, 'LONGK'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ShortCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('TypedLonger', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 11, but it must be less than or equal to 10 characters. Value: PRJ-0012345'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('TypedLongerExact', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 12, but it must be less than or equal to 10 characters. Value: LONGKEY-0001'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('KeyLonger', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 12, but it must be less than or equal to 10 characters. Value: LONGKEY-0001'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_ShortVar2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('TooLongForKey', RunCard(9, 'PRJ-001XXXXXXXXXXXXXXXXXXXXX'));
        Observer.Expect('TooLongForKey', 'set=E: Validation error for Field: ShortCtl,  Message = ''The length of the string is 28, but it must be less than or equal to 10 characters. Value: PRJ-001XXXXXXXXXXXXXXXXXXXXX'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_Spaces()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('KeyBlank', RunCard(1, '  '));
        Observer.Observe('KeySpaceOne', RunCard(1, ' '));
        Observer.Observe('FiltBlank', RunCard(2, '  '));
        Observer.Observe('FiltSpaceOne', RunCard(2, ' '));
        Observer.Observe('NameBlank', RunCard(3, '  '));
        Observer.Observe('NameSpaceOne', RunCard(3, ' '));
        Observer.Observe('SqlBlank', RunCard(4, '  '));
        Observer.Expect('KeyBlank', 'set=E: Validation error for Field: KeyCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('KeySpaceOne', 'set=E: Validation error for Field: KeyCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('FiltBlank', 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('FiltSpaceOne', 'set=E: Validation error for Field: FiltCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NameBlank', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NameSpaceOne', 'set=E: Validation error for Field: NameCtl,  Message = ''The following field must be included into the table''s primary key: Field: Name Table: NB SVC Project'' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('SqlBlank', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_Spaces2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('SqlSpaceOne', RunCard(4, ' '));
        Observer.Observe('CapBlank', RunCard(5, '  '));
        Observer.Observe('CapSpaceOne', RunCard(5, ' '));
        Observer.Observe('KeyMLBlank', RunCard(8, '  '));
        Observer.Observe('NumMLBlank', RunCard(10, '  '));
        Observer.Observe('NumMLSpaceOne', RunCard(10, ' '));
        Observer.Expect('SqlSpaceOne', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('CapBlank', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('CapSpaceOne', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('KeyMLBlank', 'set=E: Validation error for Field: KeyMLCtl,  Message = ''The NB SVC KeyML does not exist. Identification fields and values: Code ML='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NumMLBlank', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('NumMLSpaceOne', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_IntKeyPadded()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('PadLead', RunCard(4, ' 5'));
        Observer.Observe('PadTrail', RunCard(4, '5 '));
        Observer.Observe('PadBoth', RunCard(4, ' 5 '));
        Observer.Observe('PadNoRow', RunCard(4, ' 9'));
        Observer.Observe('PadPrefix', RunCard(4, ' 1'));
        Observer.Observe('PadLeadZero', RunCard(4, ' 05'));
        Observer.Expect('PadLead', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('PadTrail', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('PadBoth', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('PadNoRow', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadPrefix', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''1'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadLeadZero', 'set=E: Validation error for Field: SqlCtl,  Message = ''The NB SVC Num does not exist. Identification fields and values: Code=''05'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_CaptionMLPadded()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('PadLead', RunCard(5, ' ML1'));
        Observer.Observe('PadTrail', RunCard(5, 'ML1 '));
        Observer.Observe('PadNoRow', RunCard(5, ' ZZZ'));
        Observer.Observe('PadPrefix', RunCard(5, ' ML'));
        Observer.Expect('PadLead', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('PadTrail', 'set=ok value=[ML1] validated=0 readback=[]');
        Observer.Expect('PadNoRow', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadPrefix', 'set=E: Validation error for Field: CapCtl,  Message = ''The Book ML does not exist. Identification fields and values: Code=''ML'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_PaddedShapes()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('KeyPadLead', RunCard(1, ' PRJ-001'));
        Observer.Observe('FiltPadLead', RunCard(2, ' PRJ-001'));
        Observer.Observe('TFiltPadLead', RunCard(6, ' PRJ-001'));
        Observer.Observe('KeyMLPadLead', RunCard(8, ' KM1'));
        Observer.Expect('KeyPadLead', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('FiltPadLead', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('TFiltPadLead', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('KeyMLPadLead', 'set=ok value=[KM1] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_IntKeyCaptionML()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', RunCard(10, ''));
        Observer.Observe('Exact', RunCard(10, '5'));
        Observer.Observe('Prefix', RunCard(10, '1'));
        Observer.Observe('NoRow', RunCard(10, '9'));
        Observer.Observe('LeadZero', RunCard(10, '05'));
        Observer.Observe('Letters', RunCard(10, 'a'));
        Observer.Observe('PadLead', RunCard(10, ' 5'));
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Expect('Exact', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[12] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code=''9'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('LeadZero', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code=''05'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Letters', 'set=E: Validation error for Field: NumMLCtl,  Message = ''The Number ML does not exist. Identification fields and values: Code=''A'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('PadLead', 'set=ok value=[5] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Card_ReadOnly()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Exact', RunCard(11, 'PRJ-001'));
        Observer.Observe('Prefix', RunCard(11, 'PRJ'));
        Observer.Observe('NoRow', RunCard(11, 'ZZZ'));
        Observer.Observe('Empty', RunCard(11, ''));
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=0 readback=[]');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: RoCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0 readback=[]');
        Observer.Expect('Empty', 'set=ok value=[] validated=0 readback=[]');
        Observer.Verify();
    end;

    [Test]
    procedure OpenCard_View()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', OpenModeCard(1, 0, ''));
        Observer.Observe('Exact', OpenModeCard(1, 0, 'PRJ-001'));
        Observer.Observe('Prefix', OpenModeCard(1, 0, 'PRJ'));
        Observer.Observe('NoRow', OpenModeCard(1, 0, 'ZZZ'));
        Observer.Observe('Blank', OpenModeCard(1, 0, '  '));
        Observer.Expect('Empty', 'set=ok value=[] validated=1');
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0');
        Observer.Verify();
    end;

    [Test]
    procedure OpenCard_New()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Empty', OpenModeCard(2, 0, ''));
        Observer.Observe('Exact', OpenModeCard(2, 0, 'PRJ-001'));
        Observer.Observe('Prefix', OpenModeCard(2, 0, 'PRJ'));
        Observer.Observe('NoRow', OpenModeCard(2, 0, 'ZZZ'));
        Observer.Observe('Blank', OpenModeCard(2, 0, '  '));
        Observer.Expect('Empty', 'open=E: Sorry, the current permissions prevented the action. (Page 50203 NB SVC Card Insert: Neighbors setvalue-relation-dialogs) | DB:ClientInsertDenied');
        Observer.Expect('Exact', 'open=E: Sorry, the current permissions prevented the action. (Page 50203 NB SVC Card Insert: Neighbors setvalue-relation-dialogs) | DB:ClientInsertDenied');
        Observer.Expect('Prefix', 'open=E: Sorry, the current permissions prevented the action. (Page 50203 NB SVC Card Insert: Neighbors setvalue-relation-dialogs) | DB:ClientInsertDenied');
        Observer.Expect('NoRow', 'open=E: Sorry, the current permissions prevented the action. (Page 50203 NB SVC Card Insert: Neighbors setvalue-relation-dialogs) | DB:ClientInsertDenied');
        Observer.Expect('Blank', 'open=E: Sorry, the current permissions prevented the action. (Page 50203 NB SVC Card Insert: Neighbors setvalue-relation-dialogs) | DB:ClientInsertDenied');
        Observer.Verify();
    end;

    [Test]
    procedure OpenCard_NewHeld()
    var
        Observer: Codeunit "Probe Observer";
    begin
        HeldOn := true;
        HeldText := 'HELD';
        Observer.Observe('Prefix', OpenModeCard(2, 0, 'PRJ'));
        HeldOn := true;
        HeldText := 'HELD';
        Observer.Observe('NoRow', OpenModeCard(2, 0, 'ZZZ'));
        HeldOn := true;
        HeldText := 'HELD';
        Observer.Observe('Empty', OpenModeCard(2, 0, ''));
        Observer.Expect('Prefix', 'open=E: Sorry, the current permissions prevented the action. (Page 50203 NB SVC Card Insert: Neighbors setvalue-relation-dialogs) | DB:ClientInsertDenied');
        Observer.Expect('NoRow', 'open=E: Sorry, the current permissions prevented the action. (Page 50203 NB SVC Card Insert: Neighbors setvalue-relation-dialogs) | DB:ClientInsertDenied');
        Observer.Expect('Empty', 'open=E: Sorry, the current permissions prevented the action. (Page 50203 NB SVC Card Insert: Neighbors setvalue-relation-dialogs) | DB:ClientInsertDenied');
        Observer.Verify();
    end;

    [Test]
    procedure OpenCard_ReadOnly()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('EditExact', OpenModeCard(0, 11, 'PRJ-001'));
        Observer.Observe('EditNoRow', OpenModeCard(0, 11, 'ZZZ'));
        Observer.Observe('ViewExact', OpenModeCard(1, 11, 'PRJ-001'));
        Observer.Expect('EditExact', 'set=ok value=[PRJ-001] validated=0');
        Observer.Expect('EditNoRow', 'set=E: Validation error for Field: RoCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0');
        Observer.Expect('ViewExact', 'set=ok value=[PRJ-001] validated=0');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PCard')]
    procedure RunCard_Page()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('Exact', RunPageCard(0, 'PRJ-001'));
        Observer.Observe('Prefix', RunPageCard(0, 'PRJ'));
        Observer.Observe('NoRow', RunPageCard(0, 'ZZZ'));
        Observer.Observe('Blank', RunPageCard(0, '  '));
        Observer.Expect('Exact', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('Prefix', 'set=ok value=[PRJ-001] validated=1');
        Observer.Expect('NoRow', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code=''ZZZ'''' | TestValidation value=[] validated=0');
        Observer.Expect('Blank', 'set=E: Validation error for Field: ProjectCtl,  Message = ''The NB SVC Project does not exist. Identification fields and values: Code='''''' | TestValidation value=[] validated=0');
        Observer.Verify();
    end;

}
