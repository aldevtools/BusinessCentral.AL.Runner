// The cells of the corpus probe PageVariableRunsNext.al (BC 28.5 answers). A cell that differs from BC fails with its log.

table 65000 "NRF Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByTxt; Txt) { }
    }
}

table 65001 "NRF TRow"
{
    DataClassification = SystemMetadata;
    TableType = Temporary;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByTxt; Txt) { }
    }
}

codeunit 65000 "NRF Log"
{
    SingleInstance = true;

    var
        T: Text;
        Refuse: Boolean;

    procedure Start(NewRefuse: Boolean)
    begin
        T := '';
        Refuse := NewRefuse;
    end;

    procedure Add(S: Text)
    begin
        T += S + ';';
    end;

    procedure Get(): Text
    begin
        exit(T);
    end;

    procedure MayClose(): Boolean
    begin
        exit(not Refuse);
    end;
}

page 65000 "NRF P1 C"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

page 65001 "NRF P1 CI"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    trigger OnInit()
    var
        Log: Codeunit "NRF Log";
    begin
        Log.Add('I');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

page 65002 "NRF P1 L"
{
    PageType = List;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF Row";

    layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

page 65003 "NRF P1 LI"
{
    PageType = List;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF Row";

    layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnInit()
    var
        Log: Codeunit "NRF Log";
    begin
        Log.Add('I');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

codeunit 65001 "NRF P1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NRF Log";

    local procedure Seed(Refuse: Boolean; Rows: Integer)
    var
        Row: Record "NRF Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to Rows do begin
            Row.Id := i;
            Row.Txt := Format(10 - i);
            Row.Insert();
        end;
        Log.Start(Refuse);
        ClearLastError();
    end;

    local procedure Did(Ok: Boolean)
    begin
        Log.Add(StrSubstNo('%1/%2', Ok, GetLastErrorCode()));
        ClearLastError();
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P1_Cn_1_r()
    var
        P: Page "NRF P1 C";
        F: Record "NRF Row";
    begin
        Seed(true, 1);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'Yes/FormCloseNotAllowed;sel;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P1_Cn_1_a()
    var
        P: Page "NRF P1 C";
        F: Record "NRF Row";
    begin
        Seed(false, 1);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'Yes/;sel;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P1_Cn_0_r()
    var
        P: Page "NRF P1 C";
        F: Record "NRF Row";
    begin
        Seed(true, 0);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'Yes/FormCloseNotAllowed;sel;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P1_Cn_0_a()
    var
        P: Page "NRF P1 C";
        F: Record "NRF Row";
    begin
        Seed(false, 0);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'Yes/;sel;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P1_Cn_3_r()
    var
        P: Page "NRF P1 C";
        F: Record "NRF Row";
    begin
        Seed(true, 3);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'Yes/FormCloseNotAllowed;sel;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P1_Cn_3_a()
    var
        P: Page "NRF P1 C";
        F: Record "NRF Row";
    begin
        Seed(false, 3);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'Yes/;sel;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCI')]
    procedure P1_CI_1_r()
    var
        P: Page "NRF P1 CI";
        F: Record "NRF Row";
    begin
        Seed(true, 1);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'I;Yes/FormCloseNotAllowed;sel;I;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCI')]
    procedure P1_CI_1_a()
    var
        P: Page "NRF P1 CI";
        F: Record "NRF Row";
    begin
        Seed(false, 1);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'I;Yes/;sel;I;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCI')]
    procedure P1_CI_0_r()
    var
        P: Page "NRF P1 CI";
        F: Record "NRF Row";
    begin
        Seed(true, 0);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'I;Yes/FormCloseNotAllowed;sel;I;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCI')]
    procedure P1_CI_0_a()
    var
        P: Page "NRF P1 CI";
        F: Record "NRF Row";
    begin
        Seed(false, 0);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'I;Yes/;sel;I;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCI')]
    procedure P1_CI_3_r()
    var
        P: Page "NRF P1 CI";
        F: Record "NRF Row";
    begin
        Seed(true, 3);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'I;Yes/FormCloseNotAllowed;sel;I;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCI')]
    procedure P1_CI_3_a()
    var
        P: Page "NRF P1 CI";
        F: Record "NRF Row";
    begin
        Seed(false, 3);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'I;Yes/;sel;I;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HL')]
    procedure P1_Ln_1_r()
    var
        P: Page "NRF P1 L";
        F: Record "NRF Row";
    begin
        Seed(true, 1);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'Yes/FormCloseNotAllowed;sel;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HL')]
    procedure P1_Ln_1_a()
    var
        P: Page "NRF P1 L";
        F: Record "NRF Row";
    begin
        Seed(false, 1);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'Yes/;sel;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HL')]
    procedure P1_Ln_0_r()
    var
        P: Page "NRF P1 L";
        F: Record "NRF Row";
    begin
        Seed(true, 0);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'Yes/FormCloseNotAllowed;sel;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HL')]
    procedure P1_Ln_0_a()
    var
        P: Page "NRF P1 L";
        F: Record "NRF Row";
    begin
        Seed(false, 0);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'Yes/;sel;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HL')]
    procedure P1_Ln_3_r()
    var
        P: Page "NRF P1 L";
        F: Record "NRF Row";
    begin
        Seed(true, 3);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'Yes/FormCloseNotAllowed;sel;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HL')]
    procedure P1_Ln_3_a()
    var
        P: Page "NRF P1 L";
        F: Record "NRF Row";
    begin
        Seed(false, 3);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'Yes/;sel;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLI')]
    procedure P1_LI_1_r()
    var
        P: Page "NRF P1 LI";
        F: Record "NRF Row";
    begin
        Seed(true, 1);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'I;Yes/FormCloseNotAllowed;sel;I;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLI')]
    procedure P1_LI_1_a()
    var
        P: Page "NRF P1 LI";
        F: Record "NRF Row";
    begin
        Seed(false, 1);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'I;Yes/;sel;I;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLI')]
    procedure P1_LI_0_r()
    var
        P: Page "NRF P1 LI";
        F: Record "NRF Row";
    begin
        Seed(true, 0);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'I;Yes/FormCloseNotAllowed;sel;I;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLI')]
    procedure P1_LI_0_a()
    var
        P: Page "NRF P1 LI";
        F: Record "NRF Row";
    begin
        Seed(false, 0);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'I;Yes/;sel;I;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLI')]
    procedure P1_LI_3_r()
    var
        P: Page "NRF P1 LI";
        F: Record "NRF Row";
    begin
        Seed(true, 3);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'I;Yes/FormCloseNotAllowed;sel;I;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLI')]
    procedure P1_LI_3_a()
    var
        P: Page "NRF P1 LI";
        F: Record "NRF Row";
    begin
        Seed(false, 3);
        Did(TryRun(P));
        Log.Add('sel');
        Did(TrySel(P, F));
        Log.Add(StrSubstNo('f=%1 v=%2 m=%3 n=%4', F.GetFilters(), F.GetView(false), F.MarkedOnly(), F.Count()));
        if Log.Get() <> 'I;Yes/;sel;I;Yes/;f=Id: 0 v=VERSION(1) SORTING(Field1) WHERE(Field1=1(0)) m=No n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P1 C")
    begin
        P.Run();
    end;

    [PageHandler]
    procedure HC(var P: TestPage "NRF P1 C")
    begin
    end;

    [TryFunction]
    local procedure TrySel(var P: Page "NRF P1 C"; var F: Record "NRF Row")
    begin
        P.SetSelectionFilter(F);
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P1 CI")
    begin
        P.Run();
    end;

    [PageHandler]
    procedure HCI(var P: TestPage "NRF P1 CI")
    begin
    end;

    [TryFunction]
    local procedure TrySel(var P: Page "NRF P1 CI"; var F: Record "NRF Row")
    begin
        P.SetSelectionFilter(F);
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P1 L")
    begin
        P.Run();
    end;

    [PageHandler]
    procedure HL(var P: TestPage "NRF P1 L")
    begin
    end;

    [TryFunction]
    local procedure TrySel(var P: Page "NRF P1 L"; var F: Record "NRF Row")
    begin
        P.SetSelectionFilter(F);
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P1 LI")
    begin
        P.Run();
    end;

    [PageHandler]
    procedure HLI(var P: TestPage "NRF P1 LI")
    begin
    end;

    [TryFunction]
    local procedure TrySel(var P: Page "NRF P1 LI"; var F: Record "NRF Row")
    begin
        P.SetSelectionFilter(F);
    end;
}

page 65004 "NRF P2 C"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    var
        T: Record "NRF Row" temporary;

    procedure AddOne()
    begin
        T.Id := 5;
        T.Txt := 'x';
        T.Insert();
        T.Init();
        T.Id := 0;
    end;

    procedure Rows(): Integer
    begin
        exit(T.Count());
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

page 65005 "NRF P2 L"
{
    PageType = List;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF Row";

    layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }

    var
        T: Record "NRF Row" temporary;

    procedure AddOne()
    begin
        T.Id := 5;
        T.Txt := 'x';
        T.Insert();
        T.Init();
        T.Id := 0;
    end;

    procedure Rows(): Integer
    begin
        exit(T.Count());
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

codeunit 65002 "NRF P2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NRF Log";

    local procedure Seed(Refuse: Boolean; Rows: Integer)
    var
        Row: Record "NRF Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to Rows do begin
            Row.Id := i;
            Row.Txt := Format(10 - i);
            Row.Insert();
        end;
        Log.Start(Refuse);
        ClearLastError();
    end;

    local procedure Did(Ok: Boolean)
    begin
        Log.Add(StrSubstNo('%1/%2', Ok, GetLastErrorCode()));
        ClearLastError();
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P2_C_r()
    var
        P: Page "NRF P2 C";
    begin
        Seed(true, 1);
        P.AddOne();
        Did(TryRun(P));
        Log.Add(StrSubstNo('n=%1', P.Rows()));
        if Log.Get() <> 'Yes/FormCloseNotAllowed;n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P2_C_run2_r()
    var
        P: Page "NRF P2 C";
    begin
        Seed(true, 1);
        P.AddOne();
        Did(TryRun(P));
        Did(TryRun(P));
        Log.Add(StrSubstNo('n=%1', P.Rows()));
        if Log.Get() <> 'Yes/FormCloseNotAllowed;Yes/FormCloseNotAllowed;n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P2_C_a()
    var
        P: Page "NRF P2 C";
    begin
        Seed(false, 1);
        P.AddOne();
        Did(TryRun(P));
        Log.Add(StrSubstNo('n=%1', P.Rows()));
        if Log.Get() <> 'Yes/;n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P2_C_run2_a()
    var
        P: Page "NRF P2 C";
    begin
        Seed(false, 1);
        P.AddOne();
        Did(TryRun(P));
        Did(TryRun(P));
        Log.Add(StrSubstNo('n=%1', P.Rows()));
        if Log.Get() <> 'Yes/;Yes/;n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HL')]
    procedure P2_L_r()
    var
        P: Page "NRF P2 L";
    begin
        Seed(true, 1);
        P.AddOne();
        Did(TryRun(P));
        Log.Add(StrSubstNo('n=%1', P.Rows()));
        if Log.Get() <> 'Yes/FormCloseNotAllowed;n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HL')]
    procedure P2_L_run2_r()
    var
        P: Page "NRF P2 L";
    begin
        Seed(true, 1);
        P.AddOne();
        Did(TryRun(P));
        Did(TryRun(P));
        Log.Add(StrSubstNo('n=%1', P.Rows()));
        if Log.Get() <> 'Yes/FormCloseNotAllowed;Yes/FormCloseNotAllowed;n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HL')]
    procedure P2_L_a()
    var
        P: Page "NRF P2 L";
    begin
        Seed(false, 1);
        P.AddOne();
        Did(TryRun(P));
        Log.Add(StrSubstNo('n=%1', P.Rows()));
        if Log.Get() <> 'Yes/;n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HL')]
    procedure P2_L_run2_a()
    var
        P: Page "NRF P2 L";
    begin
        Seed(false, 1);
        P.AddOne();
        Did(TryRun(P));
        Did(TryRun(P));
        Log.Add(StrSubstNo('n=%1', P.Rows()));
        if Log.Get() <> 'Yes/;Yes/;n=0;' then
            Error('OBS %1', Log.Get());
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P2 C")
    begin
        P.Run();
    end;

    [PageHandler]
    procedure HC(var P: TestPage "NRF P2 C")
    begin
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P2 L")
    begin
        P.Run();
    end;

    [PageHandler]
    procedure HL(var P: TestPage "NRF P2 L")
    begin
    end;
}

page 65006 "NRF P3 C"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    var
        G: Record "NRF Row";

    procedure SetSort()
    begin
        G.SetCurrentKey(Txt);
        G.Ascending(false);
    end;

    procedure SetDesc()
    begin
        G.Ascending(false);
    end;

    procedure SetKeyField()
    begin
        G.Id := 7;
    end;

    procedure ReadAll(): Text
    begin
        exit(StrSubstNo('key=%1 asc=%2 id=%3', G.CurrentKey(), G.Ascending(), G.Id));
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

codeunit 65003 "NRF P3"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NRF Log";

    local procedure Seed(Refuse: Boolean; Rows: Integer)
    var
        Row: Record "NRF Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to Rows do begin
            Row.Id := i;
            Row.Txt := Format(10 - i);
            Row.Insert();
        end;
        Log.Start(Refuse);
        ClearLastError();
    end;

    local procedure Did(Ok: Boolean)
    begin
        Log.Add(StrSubstNo('%1/%2', Ok, GetLastErrorCode()));
        ClearLastError();
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P3_SetSort_r()
    var
        P: Page "NRF P3 C";
    begin
        Seed(true, 1);
        P.SetSort();
        Did(TryRun(P));
        Log.Add(P.ReadAll());
        if Log.Get() <> 'Yes/FormCloseNotAllowed;key=Id asc=Yes id=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P3_SetSort_a()
    var
        P: Page "NRF P3 C";
    begin
        Seed(false, 1);
        P.SetSort();
        Did(TryRun(P));
        Log.Add(P.ReadAll());
        if Log.Get() <> 'Yes/;key=Id asc=Yes id=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P3_SetDesc_r()
    var
        P: Page "NRF P3 C";
    begin
        Seed(true, 1);
        P.SetDesc();
        Did(TryRun(P));
        Log.Add(P.ReadAll());
        if Log.Get() <> 'Yes/FormCloseNotAllowed;key=Id asc=Yes id=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P3_SetDesc_a()
    var
        P: Page "NRF P3 C";
    begin
        Seed(false, 1);
        P.SetDesc();
        Did(TryRun(P));
        Log.Add(P.ReadAll());
        if Log.Get() <> 'Yes/;key=Id asc=Yes id=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P3_SetKeyField_r()
    var
        P: Page "NRF P3 C";
    begin
        Seed(true, 1);
        P.SetKeyField();
        Did(TryRun(P));
        Log.Add(P.ReadAll());
        if Log.Get() <> 'Yes/FormCloseNotAllowed;key=Id asc=Yes id=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P3_SetKeyField_a()
    var
        P: Page "NRF P3 C";
    begin
        Seed(false, 1);
        P.SetKeyField();
        Did(TryRun(P));
        Log.Add(P.ReadAll());
        if Log.Get() <> 'Yes/;key=Id asc=Yes id=0;' then
            Error('OBS %1', Log.Get());
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P3 C")
    begin
        P.Run();
    end;

    [PageHandler]
    procedure HC(var P: TestPage "NRF P3 C")
    begin
    end;
}

page 65007 "NRF P4 C"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

pageextension 65000 "NRF P4 Ext" extends "NRF P4 C"
{
    trigger OnOpenPage()
    var
        Log: Codeunit "NRF Log";
    begin
        Log.Add(StrSubstNo('open g=%1', G));
        G := 7;
    end;

    var
        G: Integer;

    procedure ReadG(): Integer
    begin
        exit(G);
    end;
}

codeunit 65004 "NRF P4"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NRF Log";

    local procedure Seed(Refuse: Boolean; Rows: Integer)
    var
        Row: Record "NRF Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to Rows do begin
            Row.Id := i;
            Row.Txt := Format(10 - i);
            Row.Insert();
        end;
        Log.Start(Refuse);
        ClearLastError();
    end;

    local procedure Did(Ok: Boolean)
    begin
        Log.Add(StrSubstNo('%1/%2', Ok, GetLastErrorCode()));
        ClearLastError();
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P4_run2_r()
    var
        P: Page "NRF P4 C";
    begin
        Seed(true, 1);
        Did(TryRun(P));
        Did(TryRun(P));
        if Log.Get() <> 'open g=0;Yes/FormCloseNotAllowed;open g=0;Yes/FormCloseNotAllowed;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P4_read_r()
    var
        P: Page "NRF P4 C";
    begin
        Seed(true, 1);
        Did(TryRun(P));
        Log.Add(StrSubstNo('g=%1', P.ReadG()));
        if Log.Get() <> 'open g=0;Yes/FormCloseNotAllowed;g=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P4_run2_a()
    var
        P: Page "NRF P4 C";
    begin
        Seed(false, 1);
        Did(TryRun(P));
        Did(TryRun(P));
        if Log.Get() <> 'open g=0;Yes/;open g=0;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P4_read_a()
    var
        P: Page "NRF P4 C";
    begin
        Seed(false, 1);
        Did(TryRun(P));
        Log.Add(StrSubstNo('g=%1', P.ReadG()));
        if Log.Get() <> 'open g=0;Yes/;g=0;' then
            Error('OBS %1', Log.Get());
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P4 C")
    begin
        P.Run();
    end;

    [PageHandler]
    procedure HC(var P: TestPage "NRF P4 C")
    begin
    end;
}

page 65008 "NRF P5 D"
{
    PageType = StandardDialog;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';

    layout { area(Content) { field(FixCtl; 1) { ApplicationArea = All; Caption = 'Fix'; } } }

    trigger OnInit()
    var
        Log: Codeunit "NRF Log";
    begin
        Log.Add('I');
    end;

    procedure Touch(): Integer
    begin
        exit(1);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

page 65009 "NRF P5 C"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    trigger OnInit()
    var
        Log: Codeunit "NRF Log";
    begin
        Log.Add('I');
    end;

    procedure Touch(): Integer
    begin
        exit(1);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

codeunit 65005 "NRF P5"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NRF Log";

    local procedure Seed(Refuse: Boolean; Rows: Integer)
    var
        Row: Record "NRF Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to Rows do begin
            Row.Id := i;
            Row.Txt := Format(10 - i);
            Row.Insert();
        end;
        Log.Start(Refuse);
        ClearLastError();
    end;

    local procedure Did(Ok: Boolean)
    begin
        Log.Add(StrSubstNo('%1/%2', Ok, GetLastErrorCode()));
        ClearLastError();
    end;

    [Test]
    [HandlerFunctions('HD')]
    procedure P5_D_call_r()
    var
        P: Page "NRF P5 D";
    begin
        Seed(true, 1);
        Did(TryRun(P));
        Log.Add('use');
        Log.Add(StrSubstNo('t=%1', P.Touch()));
        if Log.Get() <> 'I;Yes/FormCloseNotAllowed;use;I;t=1;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HD')]
    procedure P5_D_call_a()
    var
        P: Page "NRF P5 D";
    begin
        Seed(false, 1);
        Did(TryRun(P));
        Log.Add('use');
        Log.Add(StrSubstNo('t=%1', P.Touch()));
        if Log.Get() <> 'I;Yes/;use;I;t=1;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HD')]
    procedure P5_D_lookup_r()
    var
        P: Page "NRF P5 D";
    begin
        Seed(true, 1);
        Did(TryRun(P));
        Log.Add('use');
        Log.Add(StrSubstNo('lm=%1', P.LookupMode()));
        if Log.Get() <> 'I;Yes/FormCloseNotAllowed;use;I;lm=No;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HD')]
    procedure P5_D_lookup_a()
    var
        P: Page "NRF P5 D";
    begin
        Seed(false, 1);
        Did(TryRun(P));
        Log.Add('use');
        Log.Add(StrSubstNo('lm=%1', P.LookupMode()));
        if Log.Get() <> 'I;Yes/;use;I;lm=No;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HD')]
    procedure P5_D_caption_r()
    var
        P: Page "NRF P5 D";
    begin
        Seed(true, 1);
        Did(TryRun(P));
        Log.Add('use');
        Log.Add(StrSubstNo('cap=%1', P.Caption()));
        if Log.Get() <> 'I;Yes/FormCloseNotAllowed;use;I;cap=Cap;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HD')]
    procedure P5_D_caption_a()
    var
        P: Page "NRF P5 D";
    begin
        Seed(false, 1);
        Did(TryRun(P));
        Log.Add('use');
        Log.Add(StrSubstNo('cap=%1', P.Caption()));
        if Log.Get() <> 'I;Yes/;use;I;cap=Cap;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HD')]
    procedure P5_D_editable_r()
    var
        P: Page "NRF P5 D";
    begin
        Seed(true, 1);
        Did(TryRun(P));
        Log.Add('use');
        Log.Add(StrSubstNo('ed=%1', P.Editable()));
        if Log.Get() <> 'I;Yes/FormCloseNotAllowed;use;I;ed=Yes;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HD')]
    procedure P5_D_editable_a()
    var
        P: Page "NRF P5 D";
    begin
        Seed(false, 1);
        Did(TryRun(P));
        Log.Add('use');
        Log.Add(StrSubstNo('ed=%1', P.Editable()));
        if Log.Get() <> 'I;Yes/;use;I;ed=Yes;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HD')]
    procedure P5_D_setcaption_r()
    var
        P: Page "NRF P5 D";
    begin
        Seed(true, 1);
        Did(TryRun(P));
        Log.Add('use');
        P.Caption('New');
        if Log.Get() <> 'I;Yes/FormCloseNotAllowed;use;I;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HD')]
    procedure P5_D_setcaption_a()
    var
        P: Page "NRF P5 D";
    begin
        Seed(false, 1);
        Did(TryRun(P));
        Log.Add('use');
        P.Caption('New');
        if Log.Get() <> 'I;Yes/;use;I;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HD')]
    procedure P5_D_run_r()
    var
        P: Page "NRF P5 D";
    begin
        Seed(true, 1);
        Did(TryRun(P));
        Log.Add('use');
        Did(TryRun(P));
        if Log.Get() <> 'I;Yes/FormCloseNotAllowed;use;I;Yes/FormCloseNotAllowed;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HD')]
    procedure P5_D_run_a()
    var
        P: Page "NRF P5 D";
    begin
        Seed(false, 1);
        Did(TryRun(P));
        Log.Add('use');
        Did(TryRun(P));
        if Log.Get() <> 'I;Yes/;use;I;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P5_C_call_r()
    var
        P: Page "NRF P5 C";
    begin
        Seed(true, 1);
        Did(TryRun(P));
        Log.Add('use');
        Log.Add(StrSubstNo('t=%1', P.Touch()));
        if Log.Get() <> 'I;Yes/FormCloseNotAllowed;use;I;t=1;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P5_C_call_a()
    var
        P: Page "NRF P5 C";
    begin
        Seed(false, 1);
        Did(TryRun(P));
        Log.Add('use');
        Log.Add(StrSubstNo('t=%1', P.Touch()));
        if Log.Get() <> 'I;Yes/;use;I;t=1;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P5_C_lookup_r()
    var
        P: Page "NRF P5 C";
    begin
        Seed(true, 1);
        Did(TryRun(P));
        Log.Add('use');
        Log.Add(StrSubstNo('lm=%1', P.LookupMode()));
        if Log.Get() <> 'I;Yes/FormCloseNotAllowed;use;I;lm=No;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P5_C_lookup_a()
    var
        P: Page "NRF P5 C";
    begin
        Seed(false, 1);
        Did(TryRun(P));
        Log.Add('use');
        Log.Add(StrSubstNo('lm=%1', P.LookupMode()));
        if Log.Get() <> 'I;Yes/;use;I;lm=No;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P5_C_caption_r()
    var
        P: Page "NRF P5 C";
    begin
        Seed(true, 1);
        Did(TryRun(P));
        Log.Add('use');
        Log.Add(StrSubstNo('cap=%1', P.Caption()));
        if Log.Get() <> 'I;Yes/FormCloseNotAllowed;use;I;cap=Cap;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P5_C_caption_a()
    var
        P: Page "NRF P5 C";
    begin
        Seed(false, 1);
        Did(TryRun(P));
        Log.Add('use');
        Log.Add(StrSubstNo('cap=%1', P.Caption()));
        if Log.Get() <> 'I;Yes/;use;I;cap=Cap;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P5_C_editable_r()
    var
        P: Page "NRF P5 C";
    begin
        Seed(true, 1);
        Did(TryRun(P));
        Log.Add('use');
        Log.Add(StrSubstNo('ed=%1', P.Editable()));
        if Log.Get() <> 'I;Yes/FormCloseNotAllowed;use;I;ed=Yes;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P5_C_editable_a()
    var
        P: Page "NRF P5 C";
    begin
        Seed(false, 1);
        Did(TryRun(P));
        Log.Add('use');
        Log.Add(StrSubstNo('ed=%1', P.Editable()));
        if Log.Get() <> 'I;Yes/;use;I;ed=Yes;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P5_C_setcaption_r()
    var
        P: Page "NRF P5 C";
    begin
        Seed(true, 1);
        Did(TryRun(P));
        Log.Add('use');
        P.Caption('New');
        if Log.Get() <> 'I;Yes/FormCloseNotAllowed;use;I;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P5_C_setcaption_a()
    var
        P: Page "NRF P5 C";
    begin
        Seed(false, 1);
        Did(TryRun(P));
        Log.Add('use');
        P.Caption('New');
        if Log.Get() <> 'I;Yes/;use;I;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P5_C_run_r()
    var
        P: Page "NRF P5 C";
    begin
        Seed(true, 1);
        Did(TryRun(P));
        Log.Add('use');
        Did(TryRun(P));
        if Log.Get() <> 'I;Yes/FormCloseNotAllowed;use;I;Yes/FormCloseNotAllowed;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P5_C_run_a()
    var
        P: Page "NRF P5 C";
    begin
        Seed(false, 1);
        Did(TryRun(P));
        Log.Add('use');
        Did(TryRun(P));
        if Log.Get() <> 'I;Yes/;use;I;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P5_C_getrec_r()
    var
        P: Page "NRF P5 C";
        Row: Record "NRF Row";
    begin
        Seed(true, 1);
        Did(TryRun(P));
        Log.Add('use');
        P.GetRecord(Row); Log.Add(StrSubstNo('id=%1', Row.Id));
        if Log.Get() <> 'I;Yes/FormCloseNotAllowed;use;I;id=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P5_C_getrec_a()
    var
        P: Page "NRF P5 C";
        Row: Record "NRF Row";
    begin
        Seed(false, 1);
        Did(TryRun(P));
        Log.Add('use');
        P.GetRecord(Row); Log.Add(StrSubstNo('id=%1', Row.Id));
        if Log.Get() <> 'I;Yes/;use;I;id=0;' then
            Error('OBS %1', Log.Get());
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P5 D")
    begin
        P.Run();
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P5 C")
    begin
        P.Run();
    end;

    [PageHandler]
    procedure HD(var P: TestPage "NRF P5 D")
    begin
    end;

    [PageHandler]
    procedure HC(var P: TestPage "NRF P5 C")
    begin
    end;
}

page 65010 "NRF P6 C"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    trigger OnOpenPage()
    var
        Log: Codeunit "NRF Log";
    begin
        Log.Add(StrSubstNo('open id=%1', Rec.Id));
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

page 65011 "NRF P6 CE"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

codeunit 65006 "NRF P6 C Ev"
{
    [EventSubscriber(ObjectType::Page, Page::"NRF P6 CE", 'OnOpenPageEvent', '', false, false)]
    local procedure Opened(var Rec: Record "NRF Row")
    var
        Log: Codeunit "NRF Log";
    begin
        Log.Add(StrSubstNo('ev id=%1', Rec.Id));
    end;
}

page 65012 "NRF P6 L"
{
    PageType = List;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF Row";

    layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    var
        Log: Codeunit "NRF Log";
    begin
        Log.Add(StrSubstNo('open id=%1', Rec.Id));
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

page 65013 "NRF P6 LE"
{
    PageType = List;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF Row";

    layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

codeunit 65007 "NRF P6 L Ev"
{
    [EventSubscriber(ObjectType::Page, Page::"NRF P6 LE", 'OnOpenPageEvent', '', false, false)]
    local procedure Opened(var Rec: Record "NRF Row")
    var
        Log: Codeunit "NRF Log";
    begin
        Log.Add(StrSubstNo('ev id=%1', Rec.Id));
    end;
}

codeunit 65008 "NRF P6"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NRF Log";

    local procedure Seed(Refuse: Boolean; Rows: Integer)
    var
        Row: Record "NRF Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to Rows do begin
            Row.Id := i;
            Row.Txt := Format(10 - i);
            Row.Insert();
        end;
        Log.Start(Refuse);
        ClearLastError();
    end;

    local procedure Did(Ok: Boolean)
    begin
        Log.Add(StrSubstNo('%1/%2', Ok, GetLastErrorCode()));
        ClearLastError();
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P6_Co_1_r()
    var
        P: Page "NRF P6 C";
        Row: Record "NRF Row";
    begin
        Seed(true, 1);
        Row.Get(1);
        P.SetRecord(Row);
        Did(TryRun(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=1;shows 1;Yes/FormCloseNotAllowed;open id=0;shows 1;Yes/FormCloseNotAllowed;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P6_Co_1_a()
    var
        P: Page "NRF P6 C";
        Row: Record "NRF Row";
    begin
        Seed(false, 1);
        Row.Get(1);
        P.SetRecord(Row);
        Did(TryRun(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=1;shows 1;Yes/;open id=0;shows 1;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P6_Co_2_r()
    var
        P: Page "NRF P6 C";
        Row: Record "NRF Row";
    begin
        Seed(true, 2);
        Row.Get(2);
        P.SetRecord(Row);
        Did(TryRun(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=2;shows 2;Yes/FormCloseNotAllowed;open id=0;shows 1;Yes/FormCloseNotAllowed;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P6_Co_2_a()
    var
        P: Page "NRF P6 C";
        Row: Record "NRF Row";
    begin
        Seed(false, 2);
        Row.Get(2);
        P.SetRecord(Row);
        Did(TryRun(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=2;shows 2;Yes/;open id=0;shows 1;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCE')]
    procedure P6_CE_1_r()
    var
        P: Page "NRF P6 CE";
        Row: Record "NRF Row";
    begin
        Seed(true, 1);
        Row.Get(1);
        P.SetRecord(Row);
        Did(TryRun(P));
        Did(TryRun(P));
        if Log.Get() <> 'ev id=1;shows 1;Yes/FormCloseNotAllowed;ev id=0;shows 1;Yes/FormCloseNotAllowed;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCE')]
    procedure P6_CE_1_a()
    var
        P: Page "NRF P6 CE";
        Row: Record "NRF Row";
    begin
        Seed(false, 1);
        Row.Get(1);
        P.SetRecord(Row);
        Did(TryRun(P));
        Did(TryRun(P));
        if Log.Get() <> 'ev id=1;shows 1;Yes/;ev id=0;shows 1;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCE')]
    procedure P6_CE_2_r()
    var
        P: Page "NRF P6 CE";
        Row: Record "NRF Row";
    begin
        Seed(true, 2);
        Row.Get(2);
        P.SetRecord(Row);
        Did(TryRun(P));
        Did(TryRun(P));
        if Log.Get() <> 'ev id=2;shows 2;Yes/FormCloseNotAllowed;ev id=0;shows 1;Yes/FormCloseNotAllowed;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCE')]
    procedure P6_CE_2_a()
    var
        P: Page "NRF P6 CE";
        Row: Record "NRF Row";
    begin
        Seed(false, 2);
        Row.Get(2);
        P.SetRecord(Row);
        Did(TryRun(P));
        Did(TryRun(P));
        if Log.Get() <> 'ev id=2;shows 2;Yes/;ev id=0;shows 1;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HL')]
    procedure P6_Lo_1_r()
    var
        P: Page "NRF P6 L";
        Row: Record "NRF Row";
    begin
        Seed(true, 1);
        Row.Get(1);
        P.SetRecord(Row);
        Did(TryRun(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=1;shows 1;Yes/FormCloseNotAllowed;open id=0;shows 1;Yes/FormCloseNotAllowed;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HL')]
    procedure P6_Lo_1_a()
    var
        P: Page "NRF P6 L";
        Row: Record "NRF Row";
    begin
        Seed(false, 1);
        Row.Get(1);
        P.SetRecord(Row);
        Did(TryRun(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=1;shows 1;Yes/;open id=0;shows 1;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HL')]
    procedure P6_Lo_2_r()
    var
        P: Page "NRF P6 L";
        Row: Record "NRF Row";
    begin
        Seed(true, 2);
        Row.Get(2);
        P.SetRecord(Row);
        Did(TryRun(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=2;shows 2;Yes/FormCloseNotAllowed;open id=0;shows 1;Yes/FormCloseNotAllowed;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HL')]
    procedure P6_Lo_2_a()
    var
        P: Page "NRF P6 L";
        Row: Record "NRF Row";
    begin
        Seed(false, 2);
        Row.Get(2);
        P.SetRecord(Row);
        Did(TryRun(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=2;shows 2;Yes/;open id=0;shows 1;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLE')]
    procedure P6_LE_1_r()
    var
        P: Page "NRF P6 LE";
        Row: Record "NRF Row";
    begin
        Seed(true, 1);
        Row.Get(1);
        P.SetRecord(Row);
        Did(TryRun(P));
        Did(TryRun(P));
        if Log.Get() <> 'ev id=1;shows 1;Yes/FormCloseNotAllowed;ev id=0;shows 1;Yes/FormCloseNotAllowed;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLE')]
    procedure P6_LE_1_a()
    var
        P: Page "NRF P6 LE";
        Row: Record "NRF Row";
    begin
        Seed(false, 1);
        Row.Get(1);
        P.SetRecord(Row);
        Did(TryRun(P));
        Did(TryRun(P));
        if Log.Get() <> 'ev id=1;shows 1;Yes/;ev id=0;shows 1;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLE')]
    procedure P6_LE_2_r()
    var
        P: Page "NRF P6 LE";
        Row: Record "NRF Row";
    begin
        Seed(true, 2);
        Row.Get(2);
        P.SetRecord(Row);
        Did(TryRun(P));
        Did(TryRun(P));
        if Log.Get() <> 'ev id=2;shows 2;Yes/FormCloseNotAllowed;ev id=0;shows 1;Yes/FormCloseNotAllowed;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLE')]
    procedure P6_LE_2_a()
    var
        P: Page "NRF P6 LE";
        Row: Record "NRF Row";
    begin
        Seed(false, 2);
        Row.Get(2);
        P.SetRecord(Row);
        Did(TryRun(P));
        Did(TryRun(P));
        if Log.Get() <> 'ev id=2;shows 2;Yes/;ev id=0;shows 1;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P6 C")
    begin
        P.Run();
    end;

    [PageHandler]
    procedure HC(var P: TestPage "NRF P6 C")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P6 CE")
    begin
        P.Run();
    end;

    [PageHandler]
    procedure HCE(var P: TestPage "NRF P6 CE")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P6 L")
    begin
        P.Run();
    end;

    [PageHandler]
    procedure HL(var P: TestPage "NRF P6 L")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P6 LE")
    begin
        P.Run();
    end;

    [PageHandler]
    procedure HLE(var P: TestPage "NRF P6 LE")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;
}

page 65014 "NRF P8 S C"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    trigger OnOpenPage()
    var
        Log: Codeunit "NRF Log";
    begin
        Log.Add(StrSubstNo('open id=%1 n=%2 f=%3', Rec.Id, Rec.Count(), Rec.GetFilters()));
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

page 65015 "NRF P8 S L"
{
    PageType = List;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF Row";

    layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    var
        Log: Codeunit "NRF Log";
    begin
        Log.Add(StrSubstNo('open id=%1 n=%2 f=%3', Rec.Id, Rec.Count(), Rec.GetFilters()));
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

page 65016 "NRF P8 ST C"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF Row";
    SourceTableTemporary = true;

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    trigger OnOpenPage()
    var
        Log: Codeunit "NRF Log";
        i: Integer;
    begin
        Log.Add(StrSubstNo('open id=%1 n=%2 f=%3', Rec.Id, Rec.Count(), Rec.GetFilters()));
        if Rec.IsEmpty() then
            for i := 1 to 3 do begin
                Rec.Id := i;
                Rec.Insert();
            end;
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

page 65017 "NRF P8 ST L"
{
    PageType = List;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF Row";
    SourceTableTemporary = true;

    layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    var
        Log: Codeunit "NRF Log";
        i: Integer;
    begin
        Log.Add(StrSubstNo('open id=%1 n=%2 f=%3', Rec.Id, Rec.Count(), Rec.GetFilters()));
        if Rec.IsEmpty() then
            for i := 1 to 3 do begin
                Rec.Id := i;
                Rec.Insert();
            end;
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

page 65018 "NRF P8 TT C"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF TRow";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    trigger OnOpenPage()
    var
        Log: Codeunit "NRF Log";
        i: Integer;
    begin
        Log.Add(StrSubstNo('open id=%1 n=%2 f=%3', Rec.Id, Rec.Count(), Rec.GetFilters()));
        if Rec.IsEmpty() then
            for i := 1 to 3 do begin
                Rec.Id := i;
                Rec.Insert();
            end;
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

page 65019 "NRF P8 TT L"
{
    PageType = List;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF TRow";

    layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    var
        Log: Codeunit "NRF Log";
        i: Integer;
    begin
        Log.Add(StrSubstNo('open id=%1 n=%2 f=%3', Rec.Id, Rec.Count(), Rec.GetFilters()));
        if Rec.IsEmpty() then
            for i := 1 to 3 do begin
                Rec.Id := i;
                Rec.Insert();
            end;
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

codeunit 65009 "NRF P8"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NRF Log";

    local procedure Seed(Refuse: Boolean; Rows: Integer)
    var
        Row: Record "NRF Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to Rows do begin
            Row.Id := i;
            Row.Txt := Format(10 - i);
            Row.Insert();
        end;
        Log.Start(Refuse);
        ClearLastError();
    end;

    local procedure Did(Ok: Boolean)
    begin
        Log.Add(StrSubstNo('%1/%2', Ok, GetLastErrorCode()));
        ClearLastError();
    end;

    [Test]
    [HandlerFunctions('MSC,RSC')]
    procedure P8_S_C_none()
    var
        P: Page "NRF P8 S C";
        Row: Record "NRF Row";
    begin
        Seed(false, 3);
        Did(TryModal(P));
        Did(TryModal(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=0 n=3 f=;shows 1;to 2;Yes/;open id=2 n=3 f=;shows 2;to 2;Yes/;open id=2 n=3 f=;shows 2;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('MSC,RSC')]
    procedure P8_S_C_rec()
    var
        P: Page "NRF P8 S C";
        Row: Record "NRF Row";
    begin
        Seed(false, 3);
        Row.Id := 1;
        P.SetRecord(Row);
        Did(TryModal(P));
        Did(TryModal(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=1 n=3 f=;shows 1;to 2;Yes/;open id=2 n=3 f=;shows 2;to 2;Yes/;open id=2 n=3 f=;shows 2;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('MSC,RSC')]
    procedure P8_S_C_view()
    var
        P: Page "NRF P8 S C";
        Row: Record "NRF Row";
    begin
        Seed(false, 3);
        Row.SetRange(Id, 1, 2);
        P.SetTableView(Row);
        Did(TryModal(P));
        Did(TryModal(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=0 n=2 f=Id: 1..2;shows 1;to 2;Yes/;open id=2 n=2 f=Id: 1..2;shows 2;to 2;Yes/;open id=2 n=2 f=Id: 1..2;shows 2;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('MSL,RSL')]
    procedure P8_S_L_none()
    var
        P: Page "NRF P8 S L";
        Row: Record "NRF Row";
    begin
        Seed(false, 3);
        Did(TryModal(P));
        Did(TryModal(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=0 n=3 f=;shows 1;to 2;Yes/;open id=2 n=3 f=;shows 2;to 2;Yes/;open id=2 n=3 f=;shows 2;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('MSL,RSL')]
    procedure P8_S_L_rec()
    var
        P: Page "NRF P8 S L";
        Row: Record "NRF Row";
    begin
        Seed(false, 3);
        Row.Id := 1;
        P.SetRecord(Row);
        Did(TryModal(P));
        Did(TryModal(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=1 n=3 f=;shows 1;to 2;Yes/;open id=2 n=3 f=;shows 2;to 2;Yes/;open id=2 n=3 f=;shows 2;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('MSL,RSL')]
    procedure P8_S_L_view()
    var
        P: Page "NRF P8 S L";
        Row: Record "NRF Row";
    begin
        Seed(false, 3);
        Row.SetRange(Id, 1, 2);
        P.SetTableView(Row);
        Did(TryModal(P));
        Did(TryModal(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=0 n=2 f=Id: 1..2;shows 1;to 2;Yes/;open id=2 n=2 f=Id: 1..2;shows 2;to 2;Yes/;open id=2 n=2 f=Id: 1..2;shows 2;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('MSTC,RSTC')]
    procedure P8_ST_C_none()
    var
        P: Page "NRF P8 ST C";
        Row: Record "NRF Row";
    begin
        Seed(false, 3);
        Did(TryModal(P));
        Did(TryModal(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=0 n=0 f=;shows 3;to 2;Yes/;open id=2 n=3 f=;shows 2;to 2;Yes/;open id=2 n=3 f=;shows 2;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('MSTC,RSTC')]
    procedure P8_ST_C_rec()
    var
        P: Page "NRF P8 ST C";
        Row: Record "NRF Row";
    begin
        Seed(false, 3);
        Row.Id := 1;
        P.SetRecord(Row);
        Did(TryModal(P));
        Did(TryModal(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=1 n=0 f=;shows 1;to 2;Yes/;open id=2 n=3 f=;shows 2;to 2;Yes/;open id=2 n=3 f=;shows 2;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('MSTC,RSTC')]
    procedure P8_ST_C_view()
    var
        P: Page "NRF P8 ST C";
        Row: Record "NRF Row";
    begin
        Seed(false, 3);
        Row.SetRange(Id, 1, 2);
        P.SetTableView(Row);
        Did(TryModal(P));
        Did(TryModal(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=0 n=0 f=Id: 1..2;shows 2;to 2;Yes/;open id=2 n=2 f=Id: 1..2;shows 2;to 2;Yes/;open id=2 n=2 f=Id: 1..2;shows 2;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('MSTL,RSTL')]
    procedure P8_ST_L_none()
    var
        P: Page "NRF P8 ST L";
        Row: Record "NRF Row";
    begin
        Seed(false, 3);
        Did(TryModal(P));
        Did(TryModal(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=0 n=0 f=;shows 3;to 2;Yes/;open id=2 n=3 f=;shows 2;to 2;Yes/;open id=2 n=3 f=;shows 2;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('MSTL,RSTL')]
    procedure P8_ST_L_rec()
    var
        P: Page "NRF P8 ST L";
        Row: Record "NRF Row";
    begin
        Seed(false, 3);
        Row.Id := 1;
        P.SetRecord(Row);
        Did(TryModal(P));
        Did(TryModal(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=1 n=0 f=;shows 3;to 2;Yes/;open id=2 n=3 f=;shows 2;to 2;Yes/;open id=2 n=3 f=;shows 2;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('MSTL,RSTL')]
    procedure P8_ST_L_view()
    var
        P: Page "NRF P8 ST L";
        Row: Record "NRF Row";
    begin
        Seed(false, 3);
        Row.SetRange(Id, 1, 2);
        P.SetTableView(Row);
        Did(TryModal(P));
        Did(TryModal(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=0 n=0 f=Id: 1..2;shows 2;to 2;Yes/;open id=2 n=2 f=Id: 1..2;shows 2;to 2;Yes/;open id=2 n=2 f=Id: 1..2;shows 2;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('MTTC,RTTC')]
    procedure P8_TT_C_none()
    var
        P: Page "NRF P8 TT C";
        Row: Record "NRF TRow";
    begin
        Seed(false, 3);
        Did(TryModal(P));
        Did(TryModal(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=0 n=0 f=;shows 3;to 2;Yes/;open id=2 n=3 f=;shows 2;to 2;Yes/;open id=2 n=3 f=;shows 2;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('MTTC,RTTC')]
    procedure P8_TT_C_rec()
    var
        P: Page "NRF P8 TT C";
        Row: Record "NRF TRow";
    begin
        Seed(false, 3);
        Row.Id := 1;
        P.SetRecord(Row);
        Did(TryModal(P));
        Did(TryModal(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=1 n=0 f=;shows 1;to 2;Yes/;open id=2 n=3 f=;shows 2;to 2;Yes/;open id=2 n=3 f=;shows 2;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('MTTC,RTTC')]
    procedure P8_TT_C_view()
    var
        P: Page "NRF P8 TT C";
        Row: Record "NRF TRow";
    begin
        Seed(false, 3);
        Row.SetRange(Id, 1, 2);
        P.SetTableView(Row);
        Did(TryModal(P));
        Did(TryModal(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=0 n=0 f=Id: 1..2;shows 2;to 2;Yes/;open id=2 n=2 f=Id: 1..2;shows 2;to 2;Yes/;open id=2 n=2 f=Id: 1..2;shows 2;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('MTTL,RTTL')]
    procedure P8_TT_L_none()
    var
        P: Page "NRF P8 TT L";
        Row: Record "NRF TRow";
    begin
        Seed(false, 3);
        Did(TryModal(P));
        Did(TryModal(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=0 n=0 f=;shows 3;to 2;Yes/;open id=2 n=3 f=;shows 2;to 2;Yes/;open id=2 n=3 f=;shows 2;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('MTTL,RTTL')]
    procedure P8_TT_L_rec()
    var
        P: Page "NRF P8 TT L";
        Row: Record "NRF TRow";
    begin
        Seed(false, 3);
        Row.Id := 1;
        P.SetRecord(Row);
        Did(TryModal(P));
        Did(TryModal(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=1 n=0 f=;shows 3;to 2;Yes/;open id=2 n=3 f=;shows 2;to 2;Yes/;open id=2 n=3 f=;shows 2;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('MTTL,RTTL')]
    procedure P8_TT_L_view()
    var
        P: Page "NRF P8 TT L";
        Row: Record "NRF TRow";
    begin
        Seed(false, 3);
        Row.SetRange(Id, 1, 2);
        P.SetTableView(Row);
        Did(TryModal(P));
        Did(TryModal(P));
        Did(TryRun(P));
        if Log.Get() <> 'open id=0 n=0 f=Id: 1..2;shows 2;to 2;Yes/;open id=2 n=2 f=Id: 1..2;shows 2;to 2;Yes/;open id=2 n=2 f=Id: 1..2;shows 2;Yes/;' then
            Error('OBS %1', Log.Get());
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P8 S C")
    begin
        P.Run();
    end;

    [TryFunction]
    local procedure TryModal(var P: Page "NRF P8 S C")
    begin
        P.RunModal();
    end;

    [ModalPageHandler]
    procedure MSC(var P: TestPage "NRF P8 S C")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
        P.GoToKey(2);
        Log.Add('to ' + P.IdCtl.Value());
    end;

    [PageHandler]
    procedure RSC(var P: TestPage "NRF P8 S C")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P8 S L")
    begin
        P.Run();
    end;

    [TryFunction]
    local procedure TryModal(var P: Page "NRF P8 S L")
    begin
        P.RunModal();
    end;

    [ModalPageHandler]
    procedure MSL(var P: TestPage "NRF P8 S L")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
        P.GoToKey(2);
        Log.Add('to ' + P.IdCtl.Value());
    end;

    [PageHandler]
    procedure RSL(var P: TestPage "NRF P8 S L")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P8 ST C")
    begin
        P.Run();
    end;

    [TryFunction]
    local procedure TryModal(var P: Page "NRF P8 ST C")
    begin
        P.RunModal();
    end;

    [ModalPageHandler]
    procedure MSTC(var P: TestPage "NRF P8 ST C")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
        P.GoToKey(2);
        Log.Add('to ' + P.IdCtl.Value());
    end;

    [PageHandler]
    procedure RSTC(var P: TestPage "NRF P8 ST C")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P8 ST L")
    begin
        P.Run();
    end;

    [TryFunction]
    local procedure TryModal(var P: Page "NRF P8 ST L")
    begin
        P.RunModal();
    end;

    [ModalPageHandler]
    procedure MSTL(var P: TestPage "NRF P8 ST L")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
        P.GoToKey(2);
        Log.Add('to ' + P.IdCtl.Value());
    end;

    [PageHandler]
    procedure RSTL(var P: TestPage "NRF P8 ST L")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P8 TT C")
    begin
        P.Run();
    end;

    [TryFunction]
    local procedure TryModal(var P: Page "NRF P8 TT C")
    begin
        P.RunModal();
    end;

    [ModalPageHandler]
    procedure MTTC(var P: TestPage "NRF P8 TT C")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
        P.GoToKey(2);
        Log.Add('to ' + P.IdCtl.Value());
    end;

    [PageHandler]
    procedure RTTC(var P: TestPage "NRF P8 TT C")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P8 TT L")
    begin
        P.Run();
    end;

    [TryFunction]
    local procedure TryModal(var P: Page "NRF P8 TT L")
    begin
        P.RunModal();
    end;

    [ModalPageHandler]
    procedure MTTL(var P: TestPage "NRF P8 TT L")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
        P.GoToKey(2);
        Log.Add('to ' + P.IdCtl.Value());
    end;

    [PageHandler]
    procedure RTTL(var P: TestPage "NRF P8 TT L")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;
}

page 65020 "NRF P9 C"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    var
        G: Integer;

    trigger OnInit()
    var
        Log: Codeunit "NRF Log";
    begin
        Log.Add('I');
    end;

    trigger OnOpenPage()
    begin
        G := 7;
    end;

    procedure ReadG(): Integer
    begin
        exit(G);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

page 65021 "NRF P9 L"
{
    PageType = List;
    UsageCategory = None;
    ApplicationArea = All;
    Caption = 'Cap';
    SourceTable = "NRF Row";

    layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }

    var
        G: Integer;

    trigger OnInit()
    var
        Log: Codeunit "NRF Log";
    begin
        Log.Add('I');
    end;

    trigger OnOpenPage()
    begin
        G := 7;
    end;

    procedure ReadG(): Integer
    begin
        exit(G);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRF Log";
    begin
        exit(Log.MayClose());
    end;
}

codeunit 65010 "NRF P9"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NRF Log";

    local procedure Seed(Refuse: Boolean; Rows: Integer)
    var
        Row: Record "NRF Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to Rows do begin
            Row.Id := i;
            Row.Txt := Format(10 - i);
            Row.Insert();
        end;
        Log.Start(Refuse);
        ClearLastError();
    end;

    local procedure Did(Ok: Boolean)
    begin
        Log.Add(StrSubstNo('%1/%2', Ok, GetLastErrorCode()));
        ClearLastError();
    end;

    [Test]
    procedure P9_C_closed_r()
    var
        P: Page "NRF P9 C";
        TP: TestPage "NRF P9 C";
    begin
        Seed(true, 1);
        TP.Trap();
        Did(TryRun(P));
        Did(TryClose(TP));
        Log.Add(StrSubstNo('g=%1', P.ReadG()));
        if Log.Get() <> 'I;Yes/;Yes/FormCloseNotAllowed;I;g=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P9_C_open_r()
    var
        P: Page "NRF P9 C";
        TP: TestPage "NRF P9 C";
    begin
        Seed(true, 1);
        TP.Trap();
        Did(TryRun(P));
        Log.Add(StrSubstNo('g=%1', P.ReadG()));
        Did(TryClose(TP));
        Log.Add(StrSubstNo('g=%1', P.ReadG()));
        if Log.Get() <> 'I;Yes/;I;g=0;Yes/FormCloseNotAllowed;g=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P9_C_closed_a()
    var
        P: Page "NRF P9 C";
        TP: TestPage "NRF P9 C";
    begin
        Seed(false, 1);
        TP.Trap();
        Did(TryRun(P));
        Did(TryClose(TP));
        Log.Add(StrSubstNo('g=%1', P.ReadG()));
        if Log.Get() <> 'I;Yes/;Yes/;I;g=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P9_C_open_a()
    var
        P: Page "NRF P9 C";
        TP: TestPage "NRF P9 C";
    begin
        Seed(false, 1);
        TP.Trap();
        Did(TryRun(P));
        Log.Add(StrSubstNo('g=%1', P.ReadG()));
        Did(TryClose(TP));
        Log.Add(StrSubstNo('g=%1', P.ReadG()));
        if Log.Get() <> 'I;Yes/;I;g=0;Yes/;g=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P9_L_closed_r()
    var
        P: Page "NRF P9 L";
        TP: TestPage "NRF P9 L";
    begin
        Seed(true, 1);
        TP.Trap();
        Did(TryRun(P));
        Did(TryClose(TP));
        Log.Add(StrSubstNo('g=%1', P.ReadG()));
        if Log.Get() <> 'I;Yes/;Yes/FormCloseNotAllowed;I;g=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P9_L_open_r()
    var
        P: Page "NRF P9 L";
        TP: TestPage "NRF P9 L";
    begin
        Seed(true, 1);
        TP.Trap();
        Did(TryRun(P));
        Log.Add(StrSubstNo('g=%1', P.ReadG()));
        Did(TryClose(TP));
        Log.Add(StrSubstNo('g=%1', P.ReadG()));
        if Log.Get() <> 'I;Yes/;I;g=0;Yes/FormCloseNotAllowed;g=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P9_L_closed_a()
    var
        P: Page "NRF P9 L";
        TP: TestPage "NRF P9 L";
    begin
        Seed(false, 1);
        TP.Trap();
        Did(TryRun(P));
        Did(TryClose(TP));
        Log.Add(StrSubstNo('g=%1', P.ReadG()));
        if Log.Get() <> 'I;Yes/;Yes/;I;g=0;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P9_L_open_a()
    var
        P: Page "NRF P9 L";
        TP: TestPage "NRF P9 L";
    begin
        Seed(false, 1);
        TP.Trap();
        Did(TryRun(P));
        Log.Add(StrSubstNo('g=%1', P.ReadG()));
        Did(TryClose(TP));
        Log.Add(StrSubstNo('g=%1', P.ReadG()));
        if Log.Get() <> 'I;Yes/;I;g=0;Yes/;g=0;' then
            Error('OBS %1', Log.Get());
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P9 C")
    begin
        P.Run();
    end;

    [TryFunction]
    local procedure TryClose(var TP: TestPage "NRF P9 C")
    begin
        TP.Close();
    end;

    [TryFunction]
    local procedure TryRun(var P: Page "NRF P9 L")
    begin
        P.Run();
    end;

    [TryFunction]
    local procedure TryClose(var TP: TestPage "NRF P9 L")
    begin
        TP.Close();
    end;
}
