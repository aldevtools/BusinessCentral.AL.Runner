table 62018 "R5 N Rep Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R5 N Rep";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 62018 "R5 N Rep"
{
    SourceTable = "R5 N Rep Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } } }
}

table 62019 "R5 N NoRep Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R5 N NoRep";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 62019 "R5 N NoRep"
{
    SourceTable = "R5 N NoRep Row";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } }
}

table 62020 "R5 N Mix Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R5 N Mix";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 62020 "R5 N Mix"
{
    SourceTable = "R5 N Mix Row";
    ApplicationArea = All;
    layout { area(Content) { field(Head; Rec."Code") { ApplicationArea = All; } repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } } }
}

table 62021 "R5 N Grp Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R5 N Grp";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 62021 "R5 N Grp"
{
    SourceTable = "R5 N Grp Row";
    ApplicationArea = All;
    layout { area(Content) { group(G) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } } } }
}

table 62022 "R5 N FindNoRep Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R5 N FindNoRep";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 62022 "R5 N FindNoRep"
{
    SourceTable = "R5 N FindNoRep Row";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(false);
    end;
}

table 62023 "R5 N NoIns Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R5 N NoIns";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 62023 "R5 N NoIns"
{
    SourceTable = "R5 N NoIns Row";
    ApplicationArea = All;
    InsertAllowed = false;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } } }
}

table 62024 "R5 N NoEd Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R5 N NoEd";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 62024 "R5 N NoEd"
{
    SourceTable = "R5 N NoEd Row";
    ApplicationArea = All;
    Editable = false;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } } }
}

table 62025 "R5 N NoMod Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R5 N NoMod";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 62025 "R5 N NoMod"
{
    SourceTable = "R5 N NoMod Row";
    ApplicationArea = All;
    ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } } }
}

table 62026 "R5 N Md Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R5 N Md";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 62026 "R5 N Md"
{
    SourceTable = "R5 N Md Row";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } }
}

codeunit 62004 "R5 N Tests"
{
    Subtype = Test;

    var
        Out: Text;

    [Test]
    [HandlerFunctions('H_Rep')]
    procedure Rep_S_0()
    var
        Row: Record "R5 N Rep Row";
        Pg: Page "R5 N Rep";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(Page::"R5 N Rep", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Rep')]
    procedure Rep_VL_0()
    var
        Row: Record "R5 N Rep Row";
        Pg: Page "R5 N Rep";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Rep')]
    procedure Rep_Z0_0()
    var
        Row: Record "R5 N Rep Row";
        Pg: Page "R5 N Rep";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(0, Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_RepFilt')]
    procedure RepFilt_S_2()
    var
        Row: Record "R5 N Rep Row";
        Pg: Page "R5 N Rep";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R5 N Rep", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_RepFilt')]
    procedure RepFilt_VL_2()
    var
        Row: Record "R5 N Rep Row";
        Pg: Page "R5 N Rep";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_NoRep')]
    procedure NoRep_S_0()
    var
        Row: Record "R5 N NoRep Row";
        Pg: Page "R5 N NoRep";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(Page::"R5 N NoRep", Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_NoRep')]
    procedure NoRep_VL_0()
    var
        Row: Record "R5 N NoRep Row";
        Pg: Page "R5 N NoRep";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_NoRep')]
    procedure NoRep_Z0_0()
    var
        Row: Record "R5 N NoRep Row";
        Pg: Page "R5 N NoRep";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(0, Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_NoRepFilt')]
    procedure NoRepFilt_S_2()
    var
        Row: Record "R5 N NoRep Row";
        Pg: Page "R5 N NoRep";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R5 N NoRep", Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_NoRepFilt')]
    procedure NoRepFilt_VL_2()
    var
        Row: Record "R5 N NoRep Row";
        Pg: Page "R5 N NoRep";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Mix')]
    procedure Mix_S_0()
    var
        Row: Record "R5 N Mix Row";
        Pg: Page "R5 N Mix";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(Page::"R5 N Mix", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Mix')]
    procedure Mix_VL_0()
    var
        Row: Record "R5 N Mix Row";
        Pg: Page "R5 N Mix";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Mix')]
    procedure Mix_Z0_0()
    var
        Row: Record "R5 N Mix Row";
        Pg: Page "R5 N Mix";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(0, Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_MixFilt')]
    procedure MixFilt_S_2()
    var
        Row: Record "R5 N Mix Row";
        Pg: Page "R5 N Mix";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R5 N Mix", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_MixFilt')]
    procedure MixFilt_VL_2()
    var
        Row: Record "R5 N Mix Row";
        Pg: Page "R5 N Mix";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Grp')]
    procedure Grp_S_0()
    var
        Row: Record "R5 N Grp Row";
        Pg: Page "R5 N Grp";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(Page::"R5 N Grp", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Grp')]
    procedure Grp_VL_0()
    var
        Row: Record "R5 N Grp Row";
        Pg: Page "R5 N Grp";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Grp')]
    procedure Grp_Z0_0()
    var
        Row: Record "R5 N Grp Row";
        Pg: Page "R5 N Grp";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(0, Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_GrpFilt')]
    procedure GrpFilt_S_2()
    var
        Row: Record "R5 N Grp Row";
        Pg: Page "R5 N Grp";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R5 N Grp", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_GrpFilt')]
    procedure GrpFilt_VL_2()
    var
        Row: Record "R5 N Grp Row";
        Pg: Page "R5 N Grp";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_FindNoRep')]
    procedure FindNoRep_VL_2()
    var
        Row: Record "R5 N FindNoRep Row";
        Pg: Page "R5 N FindNoRep";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_NoIns')]
    procedure NoIns_S_0()
    var
        Row: Record "R5 N NoIns Row";
        Pg: Page "R5 N NoIns";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(Page::"R5 N NoIns", Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_NoIns')]
    procedure NoIns_VL_0()
    var
        Row: Record "R5 N NoIns Row";
        Pg: Page "R5 N NoIns";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_NoEd')]
    procedure NoEd_S_0()
    var
        Row: Record "R5 N NoEd Row";
        Pg: Page "R5 N NoEd";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(Page::"R5 N NoEd", Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_NoEd')]
    procedure NoEd_VL_0()
    var
        Row: Record "R5 N NoEd Row";
        Pg: Page "R5 N NoEd";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_NoMod')]
    procedure NoMod_S_0()
    var
        Row: Record "R5 N NoMod Row";
        Pg: Page "R5 N NoMod";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(Page::"R5 N NoMod", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_NoMod')]
    procedure NoMod_VL_0()
    var
        Row: Record "R5 N NoMod Row";
        Pg: Page "R5 N NoMod";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_MdGMod')]
    procedure MdGMod_S_1()
    var
        Row: Record "R5 N Md Row";
        Pg: Page "R5 N Md";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        Row.SetRange(Name, '');
        A := Page.RunModal(Page::"R5 N Md", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_MdGMod')]
    procedure MdGMod_VL_1()
    var
        Row: Record "R5 N Md Row";
        Pg: Page "R5 N Md";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Commit();
        Out := '';
        Row.SetRange(Name, '');
        Pg.SetTableView(Row);
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_MdGFil')]
    procedure MdGFil_S_1()
    var
        Row: Record "R5 N Md Row";
        Pg: Page "R5 N Md";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        Row.SetRange(Name, '');
        A := Page.RunModal(Page::"R5 N Md", Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_MdGFil')]
    procedure MdGFil_VL_1()
    var
        Row: Record "R5 N Md Row";
        Pg: Page "R5 N Md";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Commit();
        Out := '';
        Row.SetRange(Name, '');
        Pg.SetTableView(Row);
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [ModalPageHandler]
    procedure H_Rep(var P: TestPage "R5 N Rep")
    var
        Other: Record "R5 N Rep Row";
        B: Boolean;
    begin
        if TryEnabled_Rep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Rep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Rep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_RepFilt(var P: TestPage "R5 N Rep")
    var
        Other: Record "R5 N Rep Row";
        B: Boolean;
    begin
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_Rep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Rep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Rep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Rep(var P: TestPage "R5 N Rep"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Rep(var P: TestPage "R5 N Rep"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Rep(var P: TestPage "R5 N Rep")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_NoRep(var P: TestPage "R5 N NoRep")
    var
        Other: Record "R5 N NoRep Row";
        B: Boolean;
    begin
        if TryEnabled_NoRep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoRep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoRep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_NoRepFilt(var P: TestPage "R5 N NoRep")
    var
        Other: Record "R5 N NoRep Row";
        B: Boolean;
    begin
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_NoRep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoRep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoRep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_NoRep(var P: TestPage "R5 N NoRep"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_NoRep(var P: TestPage "R5 N NoRep"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_NoRep(var P: TestPage "R5 N NoRep")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Mix(var P: TestPage "R5 N Mix")
    var
        Other: Record "R5 N Mix Row";
        B: Boolean;
    begin
        if TryEnabled_Mix(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Mix(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Mix(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_MixFilt(var P: TestPage "R5 N Mix")
    var
        Other: Record "R5 N Mix Row";
        B: Boolean;
    begin
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_Mix(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Mix(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Mix(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Mix(var P: TestPage "R5 N Mix"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Mix(var P: TestPage "R5 N Mix"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Mix(var P: TestPage "R5 N Mix")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Grp(var P: TestPage "R5 N Grp")
    var
        Other: Record "R5 N Grp Row";
        B: Boolean;
    begin
        if TryEnabled_Grp(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Grp(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Grp(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_GrpFilt(var P: TestPage "R5 N Grp")
    var
        Other: Record "R5 N Grp Row";
        B: Boolean;
    begin
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_Grp(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Grp(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Grp(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Grp(var P: TestPage "R5 N Grp"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Grp(var P: TestPage "R5 N Grp"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Grp(var P: TestPage "R5 N Grp")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_FindNoRep(var P: TestPage "R5 N FindNoRep")
    var
        Other: Record "R5 N FindNoRep Row";
        B: Boolean;
    begin
        if TryEnabled_FindNoRep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_FindNoRep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_FindNoRep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_FindNoRep(var P: TestPage "R5 N FindNoRep"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_FindNoRep(var P: TestPage "R5 N FindNoRep"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_FindNoRep(var P: TestPage "R5 N FindNoRep")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_NoIns(var P: TestPage "R5 N NoIns")
    var
        Other: Record "R5 N NoIns Row";
        B: Boolean;
    begin
        if TryEnabled_NoIns(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoIns(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoIns(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_NoIns(var P: TestPage "R5 N NoIns"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_NoIns(var P: TestPage "R5 N NoIns"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_NoIns(var P: TestPage "R5 N NoIns")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_NoEd(var P: TestPage "R5 N NoEd")
    var
        Other: Record "R5 N NoEd Row";
        B: Boolean;
    begin
        if TryEnabled_NoEd(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoEd(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoEd(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_NoEd(var P: TestPage "R5 N NoEd"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_NoEd(var P: TestPage "R5 N NoEd"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_NoEd(var P: TestPage "R5 N NoEd")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_NoMod(var P: TestPage "R5 N NoMod")
    var
        Other: Record "R5 N NoMod Row";
        B: Boolean;
    begin
        if TryEnabled_NoMod(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoMod(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoMod(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_NoMod(var P: TestPage "R5 N NoMod"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_NoMod(var P: TestPage "R5 N NoMod"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_NoMod(var P: TestPage "R5 N NoMod")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_MdGFil(var P: TestPage "R5 N Md")
    var
        Other: Record "R5 N Md Row";
        B: Boolean;
    begin
        P.Filter.SetFilter(Name, 'z');
        if TryEnabled_Md(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Md(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Md(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_MdGMod(var P: TestPage "R5 N Md")
    var
        Other: Record "R5 N Md Row";
        B: Boolean;
    begin
        Other.Get('A');
        Other.Name := 'z';
        Other.Modify();
        if TryEnabled_Md(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Md(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Md(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Md(var P: TestPage "R5 N Md"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Md(var P: TestPage "R5 N Md"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Md(var P: TestPage "R5 N Md")
    begin
        P.OK().Invoke();
    end;

}
