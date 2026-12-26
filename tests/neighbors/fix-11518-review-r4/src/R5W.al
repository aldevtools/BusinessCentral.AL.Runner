table 62010 "R5 W Rep Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R5 W Rep";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 62010 "R5 W Rep"
{
    PageType = Worksheet;
    SourceTable = "R5 W Rep Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } } }
}

table 62011 "R5 W NoRep Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R5 W NoRep";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 62011 "R5 W NoRep"
{
    PageType = Worksheet;
    SourceTable = "R5 W NoRep Row";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } }
}

table 62012 "R5 W Mix Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R5 W Mix";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 62012 "R5 W Mix"
{
    PageType = Worksheet;
    SourceTable = "R5 W Mix Row";
    ApplicationArea = All;
    layout { area(Content) { field(Head; Rec."Code") { ApplicationArea = All; } repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } } }
}

table 62013 "R5 W Grp Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R5 W Grp";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 62013 "R5 W Grp"
{
    PageType = Worksheet;
    SourceTable = "R5 W Grp Row";
    ApplicationArea = All;
    layout { area(Content) { group(G) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } } } }
}

table 62014 "R5 W FindNoRep Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R5 W FindNoRep";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 62014 "R5 W FindNoRep"
{
    PageType = Worksheet;
    SourceTable = "R5 W FindNoRep Row";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(false);
    end;
}

table 62015 "R5 W NoIns Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R5 W NoIns";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 62015 "R5 W NoIns"
{
    PageType = Worksheet;
    SourceTable = "R5 W NoIns Row";
    ApplicationArea = All;
    InsertAllowed = false;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } } }
}

table 62016 "R5 W NoEd Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R5 W NoEd";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 62016 "R5 W NoEd"
{
    PageType = Worksheet;
    SourceTable = "R5 W NoEd Row";
    ApplicationArea = All;
    Editable = false;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } } }
}

table 62017 "R5 W NoMod Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R5 W NoMod";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 62017 "R5 W NoMod"
{
    PageType = Worksheet;
    SourceTable = "R5 W NoMod Row";
    ApplicationArea = All;
    ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } } }
}

codeunit 62003 "R5 W Tests"
{
    Subtype = Test;

    var
        Out: Text;

    [Test]
    [HandlerFunctions('H_Rep')]
    procedure Rep_S_0()
    var
        Row: Record "R5 W Rep Row";
        Pg: Page "R5 W Rep";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(Page::"R5 W Rep", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Rep')]
    procedure Rep_VL_0()
    var
        Row: Record "R5 W Rep Row";
        Pg: Page "R5 W Rep";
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
        Row: Record "R5 W Rep Row";
        Pg: Page "R5 W Rep";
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
        Row: Record "R5 W Rep Row";
        Pg: Page "R5 W Rep";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R5 W Rep", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_RepFilt')]
    procedure RepFilt_VL_2()
    var
        Row: Record "R5 W Rep Row";
        Pg: Page "R5 W Rep";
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
        Row: Record "R5 W NoRep Row";
        Pg: Page "R5 W NoRep";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(Page::"R5 W NoRep", Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_NoRep')]
    procedure NoRep_VL_0()
    var
        Row: Record "R5 W NoRep Row";
        Pg: Page "R5 W NoRep";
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
        Row: Record "R5 W NoRep Row";
        Pg: Page "R5 W NoRep";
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
        Row: Record "R5 W NoRep Row";
        Pg: Page "R5 W NoRep";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R5 W NoRep", Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_NoRepFilt')]
    procedure NoRepFilt_VL_2()
    var
        Row: Record "R5 W NoRep Row";
        Pg: Page "R5 W NoRep";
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
        Row: Record "R5 W Mix Row";
        Pg: Page "R5 W Mix";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(Page::"R5 W Mix", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Mix')]
    procedure Mix_VL_0()
    var
        Row: Record "R5 W Mix Row";
        Pg: Page "R5 W Mix";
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
        Row: Record "R5 W Mix Row";
        Pg: Page "R5 W Mix";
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
        Row: Record "R5 W Mix Row";
        Pg: Page "R5 W Mix";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R5 W Mix", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_MixFilt')]
    procedure MixFilt_VL_2()
    var
        Row: Record "R5 W Mix Row";
        Pg: Page "R5 W Mix";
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
        Row: Record "R5 W Grp Row";
        Pg: Page "R5 W Grp";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(Page::"R5 W Grp", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Grp')]
    procedure Grp_VL_0()
    var
        Row: Record "R5 W Grp Row";
        Pg: Page "R5 W Grp";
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
        Row: Record "R5 W Grp Row";
        Pg: Page "R5 W Grp";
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
        Row: Record "R5 W Grp Row";
        Pg: Page "R5 W Grp";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R5 W Grp", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_GrpFilt')]
    procedure GrpFilt_VL_2()
    var
        Row: Record "R5 W Grp Row";
        Pg: Page "R5 W Grp";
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
        Row: Record "R5 W FindNoRep Row";
        Pg: Page "R5 W FindNoRep";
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
        Row: Record "R5 W NoIns Row";
        Pg: Page "R5 W NoIns";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(Page::"R5 W NoIns", Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_NoIns')]
    procedure NoIns_VL_0()
    var
        Row: Record "R5 W NoIns Row";
        Pg: Page "R5 W NoIns";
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
        Row: Record "R5 W NoEd Row";
        Pg: Page "R5 W NoEd";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(Page::"R5 W NoEd", Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_NoEd')]
    procedure NoEd_VL_0()
    var
        Row: Record "R5 W NoEd Row";
        Pg: Page "R5 W NoEd";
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
        Row: Record "R5 W NoMod Row";
        Pg: Page "R5 W NoMod";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(Page::"R5 W NoMod", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_NoMod')]
    procedure NoMod_VL_0()
    var
        Row: Record "R5 W NoMod Row";
        Pg: Page "R5 W NoMod";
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

    [ModalPageHandler]
    procedure H_Rep(var P: TestPage "R5 W Rep")
    var
        Other: Record "R5 W Rep Row";
        B: Boolean;
    begin
        if TryEnabled_Rep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Rep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Rep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_RepFilt(var P: TestPage "R5 W Rep")
    var
        Other: Record "R5 W Rep Row";
        B: Boolean;
    begin
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_Rep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Rep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Rep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Rep(var P: TestPage "R5 W Rep"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Rep(var P: TestPage "R5 W Rep"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Rep(var P: TestPage "R5 W Rep")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_NoRep(var P: TestPage "R5 W NoRep")
    var
        Other: Record "R5 W NoRep Row";
        B: Boolean;
    begin
        if TryEnabled_NoRep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoRep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoRep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_NoRepFilt(var P: TestPage "R5 W NoRep")
    var
        Other: Record "R5 W NoRep Row";
        B: Boolean;
    begin
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_NoRep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoRep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoRep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_NoRep(var P: TestPage "R5 W NoRep"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_NoRep(var P: TestPage "R5 W NoRep"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_NoRep(var P: TestPage "R5 W NoRep")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Mix(var P: TestPage "R5 W Mix")
    var
        Other: Record "R5 W Mix Row";
        B: Boolean;
    begin
        if TryEnabled_Mix(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Mix(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Mix(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_MixFilt(var P: TestPage "R5 W Mix")
    var
        Other: Record "R5 W Mix Row";
        B: Boolean;
    begin
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_Mix(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Mix(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Mix(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Mix(var P: TestPage "R5 W Mix"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Mix(var P: TestPage "R5 W Mix"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Mix(var P: TestPage "R5 W Mix")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Grp(var P: TestPage "R5 W Grp")
    var
        Other: Record "R5 W Grp Row";
        B: Boolean;
    begin
        if TryEnabled_Grp(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Grp(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Grp(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_GrpFilt(var P: TestPage "R5 W Grp")
    var
        Other: Record "R5 W Grp Row";
        B: Boolean;
    begin
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_Grp(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Grp(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Grp(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Grp(var P: TestPage "R5 W Grp"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Grp(var P: TestPage "R5 W Grp"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Grp(var P: TestPage "R5 W Grp")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_FindNoRep(var P: TestPage "R5 W FindNoRep")
    var
        Other: Record "R5 W FindNoRep Row";
        B: Boolean;
    begin
        if TryEnabled_FindNoRep(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_FindNoRep(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_FindNoRep(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_FindNoRep(var P: TestPage "R5 W FindNoRep"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_FindNoRep(var P: TestPage "R5 W FindNoRep"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_FindNoRep(var P: TestPage "R5 W FindNoRep")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_NoIns(var P: TestPage "R5 W NoIns")
    var
        Other: Record "R5 W NoIns Row";
        B: Boolean;
    begin
        if TryEnabled_NoIns(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoIns(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoIns(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_NoIns(var P: TestPage "R5 W NoIns"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_NoIns(var P: TestPage "R5 W NoIns"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_NoIns(var P: TestPage "R5 W NoIns")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_NoEd(var P: TestPage "R5 W NoEd")
    var
        Other: Record "R5 W NoEd Row";
        B: Boolean;
    begin
        if TryEnabled_NoEd(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoEd(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoEd(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_NoEd(var P: TestPage "R5 W NoEd"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_NoEd(var P: TestPage "R5 W NoEd"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_NoEd(var P: TestPage "R5 W NoEd")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_NoMod(var P: TestPage "R5 W NoMod")
    var
        Other: Record "R5 W NoMod Row";
        B: Boolean;
    begin
        if TryEnabled_NoMod(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_NoMod(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_NoMod(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_NoMod(var P: TestPage "R5 W NoMod"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_NoMod(var P: TestPage "R5 W NoMod"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_NoMod(var P: TestPage "R5 W NoMod")
    begin
        P.OK().Invoke();
    end;

}
