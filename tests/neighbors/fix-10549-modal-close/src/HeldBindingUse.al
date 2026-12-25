// The cells of the corpus probe PageRunHeldBindingUse.al (BC 28.5 answers). A cell that differs from BC fails with its log.

table 65003 "NRU Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 65015 "NRU Log"
{
    SingleInstance = true;

    var
        T: Text;
        Refuse: Boolean;
        Cell: Integer;

    procedure Start(NewCell: Integer; NewRefuse: Boolean)
    begin
        T := '';
        Cell := NewCell;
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

    procedure CurrCell(): Integer
    begin
        exit(Cell);
    end;
}

codeunit 65016 "NRU Pub"
{
    procedure Raise(Where: Text)
    var
        Log: Codeunit "NRU Log";
    begin
        Log.Add(Where);
        OnAsk();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAsk()
    begin
    end;
}

codeunit 65017 "NRU Sub"
{
    EventSubscriberInstance = Manual;

    var
        Cell: Integer;

    procedure SetCell(NewCell: Integer)
    begin
        Cell := NewCell;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NRU Pub", 'OnAsk', '', false, false)]
    local procedure Ran()
    var
        Log: Codeunit "NRU Log";
    begin
        if Cell = Log.CurrCell() then
            Log.Add('SUB');
    end;
}

page 65026 "NRU C"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NRU Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    var
        Held: Codeunit "NRU Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NRU Log";
    begin
        Held.SetCell(Log.CurrCell());
        BindSubscription(Held);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRU Log";
    begin
        Log.Add('Q');
        exit(Log.MayClose());
    end;
}

page 65027 "NRU L"
{
    PageType = List;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NRU Row";

    layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }

    var
        Held: Codeunit "NRU Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NRU Log";
    begin
        Held.SetCell(Log.CurrCell());
        BindSubscription(Held);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRU Log";
    begin
        Log.Add('Q');
        exit(Log.MayClose());
    end;
}

page 65028 "NRU D"
{
    PageType = StandardDialog;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NRU Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    var
        Held: Codeunit "NRU Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NRU Log";
    begin
        Held.SetCell(Log.CurrCell());
        BindSubscription(Held);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRU Log";
    begin
        Log.Add('Q');
        exit(Log.MayClose());
    end;
}

page 65029 "NRU F"
{
    PageType = ConfirmationDialog;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NRU Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    var
        Held: Codeunit "NRU Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NRU Log";
    begin
        Held.SetCell(Log.CurrCell());
        BindSubscription(Held);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRU Log";
    begin
        Log.Add('Q');
        exit(Log.MayClose());
    end;
}

codeunit 65018 "NRU P7"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NRU Log";

    local procedure Start(Cell: Integer; Refuse: Boolean)
    var
        Row: Record "NRU Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Log.Start(Cell, Refuse);
        ClearLastError();
    end;

    local procedure Did(Ok: Boolean)
    begin
        Log.Add(StrSubstNo('%1/%2', Ok, GetLastErrorCode()));
        ClearLastError();
    end;

    [Test]
    [HandlerFunctions('HCmtest')]
    procedure P7_C_m_static_test_r()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Start(1, true);
        Pub.Raise('before');
        Did(TryStaticCm());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_C_m_static_test_r_next()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Log.Start(1, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCmplat')]
    procedure P7_C_m_static_plat_r()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Start(2, true);
        Pub.Raise('before');
        Did(TryStaticCm());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_C_m_static_plat_r_next()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Log.Start(2, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCmtest')]
    procedure P7_C_m_var_test_r()
    var
        P: Page "NRU C";
        Pub: Codeunit "NRU Pub";
    begin
        Start(3, true);
        Pub.Raise('before');
        Did(TryVarCm(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_C_m_var_test_r_next()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Log.Start(3, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCmplat')]
    procedure P7_C_m_var_plat_r()
    var
        P: Page "NRU C";
        Pub: Codeunit "NRU Pub";
    begin
        Start(4, true);
        Pub.Raise('before');
        Did(TryVarCm(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;Q;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_C_m_var_plat_r_next()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Log.Start(4, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCrtest')]
    procedure P7_C_r_static_test_r()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Start(5, true);
        Pub.Raise('before');
        Did(TryStaticCr());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_C_r_static_test_r_next()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Log.Start(5, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCrplat')]
    procedure P7_C_r_static_plat_r()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Start(6, true);
        Pub.Raise('before');
        Did(TryStaticCr());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_C_r_static_plat_r_next()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Log.Start(6, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCrtest')]
    procedure P7_C_r_var_test_r()
    var
        P: Page "NRU C";
        Pub: Codeunit "NRU Pub";
    begin
        Start(7, true);
        Pub.Raise('before');
        Did(TryVarCr(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_C_r_var_test_r_next()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Log.Start(7, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCrplat')]
    procedure P7_C_r_var_plat_r()
    var
        P: Page "NRU C";
        Pub: Codeunit "NRU Pub";
    begin
        Start(8, true);
        Pub.Raise('before');
        Did(TryVarCr(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_C_r_var_plat_r_next()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Log.Start(8, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLmtest')]
    procedure P7_L_m_static_test_r()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Start(9, true);
        Pub.Raise('before');
        Did(TryStaticLm());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_L_m_static_test_r_next()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Log.Start(9, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLmplat')]
    procedure P7_L_m_static_plat_r()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Start(10, true);
        Pub.Raise('before');
        Did(TryStaticLm());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_L_m_static_plat_r_next()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Log.Start(10, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLmtest')]
    procedure P7_L_m_var_test_r()
    var
        P: Page "NRU L";
        Pub: Codeunit "NRU Pub";
    begin
        Start(11, true);
        Pub.Raise('before');
        Did(TryVarLm(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_L_m_var_test_r_next()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Log.Start(11, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLmplat')]
    procedure P7_L_m_var_plat_r()
    var
        P: Page "NRU L";
        Pub: Codeunit "NRU Pub";
    begin
        Start(12, true);
        Pub.Raise('before');
        Did(TryVarLm(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;Q;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_L_m_var_plat_r_next()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Log.Start(12, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLrtest')]
    procedure P7_L_r_static_test_r()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Start(13, true);
        Pub.Raise('before');
        Did(TryStaticLr());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_L_r_static_test_r_next()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Log.Start(13, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLrplat')]
    procedure P7_L_r_static_plat_r()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Start(14, true);
        Pub.Raise('before');
        Did(TryStaticLr());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_L_r_static_plat_r_next()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Log.Start(14, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLrtest')]
    procedure P7_L_r_var_test_r()
    var
        P: Page "NRU L";
        Pub: Codeunit "NRU Pub";
    begin
        Start(15, true);
        Pub.Raise('before');
        Did(TryVarLr(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_L_r_var_test_r_next()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Log.Start(15, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLrplat')]
    procedure P7_L_r_var_plat_r()
    var
        P: Page "NRU L";
        Pub: Codeunit "NRU Pub";
    begin
        Start(16, true);
        Pub.Raise('before');
        Did(TryVarLr(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_L_r_var_plat_r_next()
    var
        Pub: Codeunit "NRU Pub";
    begin
        Log.Start(16, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [ModalPageHandler]
    procedure HCmtest(var P: TestPage "NRU C")
    var
        Pub: Codeunit "NRU Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [ModalPageHandler]
    procedure HCmplat(var P: TestPage "NRU C")
    var
        Pub: Codeunit "NRU Pub";
    begin
        Pub.Raise('in');
    end;

    [PageHandler]
    procedure HCrtest(var P: TestPage "NRU C")
    var
        Pub: Codeunit "NRU Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [PageHandler]
    procedure HCrplat(var P: TestPage "NRU C")
    var
        Pub: Codeunit "NRU Pub";
    begin
        Pub.Raise('in');
    end;

    [TryFunction]
    local procedure TryStaticCm()
    begin
        Page.RunModal(Page::"NRU C");
    end;

    [TryFunction]
    local procedure TryStaticCr()
    begin
        Page.Run(Page::"NRU C");
    end;

    [TryFunction]
    local procedure TryVarCm(var P: Page "NRU C")
    begin
        P.RunModal();
    end;

    [TryFunction]
    local procedure TryVarCr(var P: Page "NRU C")
    begin
        P.Run();
    end;

    [ModalPageHandler]
    procedure HLmtest(var P: TestPage "NRU L")
    var
        Pub: Codeunit "NRU Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [ModalPageHandler]
    procedure HLmplat(var P: TestPage "NRU L")
    var
        Pub: Codeunit "NRU Pub";
    begin
        Pub.Raise('in');
    end;

    [PageHandler]
    procedure HLrtest(var P: TestPage "NRU L")
    var
        Pub: Codeunit "NRU Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [PageHandler]
    procedure HLrplat(var P: TestPage "NRU L")
    var
        Pub: Codeunit "NRU Pub";
    begin
        Pub.Raise('in');
    end;

    [TryFunction]
    local procedure TryStaticLm()
    begin
        Page.RunModal(Page::"NRU L");
    end;

    [TryFunction]
    local procedure TryStaticLr()
    begin
        Page.Run(Page::"NRU L");
    end;

    [TryFunction]
    local procedure TryVarLm(var P: Page "NRU L")
    begin
        P.RunModal();
    end;

    [TryFunction]
    local procedure TryVarLr(var P: Page "NRU L")
    begin
        P.Run();
    end;

    [ModalPageHandler]
    procedure HDmtest(var P: TestPage "NRU D")
    var
        Pub: Codeunit "NRU Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [ModalPageHandler]
    procedure HDmplat(var P: TestPage "NRU D")
    var
        Pub: Codeunit "NRU Pub";
    begin
        Pub.Raise('in');
    end;

    [PageHandler]
    procedure HDrtest(var P: TestPage "NRU D")
    var
        Pub: Codeunit "NRU Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [PageHandler]
    procedure HDrplat(var P: TestPage "NRU D")
    var
        Pub: Codeunit "NRU Pub";
    begin
        Pub.Raise('in');
    end;

    [TryFunction]
    local procedure TryStaticDm()
    begin
        Page.RunModal(Page::"NRU D");
    end;

    [TryFunction]
    local procedure TryStaticDr()
    begin
        Page.Run(Page::"NRU D");
    end;

    [TryFunction]
    local procedure TryVarDm(var P: Page "NRU D")
    begin
        P.RunModal();
    end;

    [TryFunction]
    local procedure TryVarDr(var P: Page "NRU D")
    begin
        P.Run();
    end;

    [ModalPageHandler]
    procedure HFmtest(var P: TestPage "NRU F")
    var
        Pub: Codeunit "NRU Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [ModalPageHandler]
    procedure HFmplat(var P: TestPage "NRU F")
    var
        Pub: Codeunit "NRU Pub";
    begin
        Pub.Raise('in');
    end;

    [PageHandler]
    procedure HFrtest(var P: TestPage "NRU F")
    var
        Pub: Codeunit "NRU Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [PageHandler]
    procedure HFrplat(var P: TestPage "NRU F")
    var
        Pub: Codeunit "NRU Pub";
    begin
        Pub.Raise('in');
    end;

    [TryFunction]
    local procedure TryStaticFm()
    begin
        Page.RunModal(Page::"NRU F");
    end;

    [TryFunction]
    local procedure TryStaticFr()
    begin
        Page.Run(Page::"NRU F");
    end;

    [TryFunction]
    local procedure TryVarFm(var P: Page "NRU F")
    begin
        P.RunModal();
    end;

    [TryFunction]
    local procedure TryVarFr(var P: Page "NRU F")
    begin
        P.Run();
    end;
}

page 65030 "NRU N"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NRU Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    var
        Mid: Codeunit "NRU Mid";

    trigger OnOpenPage()
    begin
        Mid.Bind();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRU Log";
    begin
        Log.Add('Q');
        exit(Log.MayClose());
    end;
}

codeunit 65019 "NRU Mid"
{
    var
        Held: Codeunit "NRU Sub";

    procedure Bind()
    var
        Log: Codeunit "NRU Log";
    begin
        Held.SetCell(Log.CurrCell());
        BindSubscription(Held);
    end;
}

codeunit 65020 "NRU P8B"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('HN')]
    procedure P8B_Nested_r()
    var
        Log: Codeunit "NRU Log";
        Pub: Codeunit "NRU Pub";
    begin
        Log.Start(901, true);
        if TryN() then;
        Pub.Raise('after');
        if Log.Get() <> 'Q;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HN')]
    procedure P8B_Nested_a()
    var
        Log: Codeunit "NRU Log";
        Pub: Codeunit "NRU Pub";
    begin
        Log.Start(902, false);
        if TryN() then;
        Pub.Raise('after');
        if Log.Get() <> 'Q;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure P8B_TwoRunsOfOneVar()
    var
        Log: Codeunit "NRU Log";
        Pub: Codeunit "NRU Pub";
        P: Page "NRU C";
    begin
        Log.Start(903, true);
        if TryV(P) then;
        Pub.Raise('first');
        Log.Start(904, false);
        if TryV(P) then;
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P8B_TestPage_r()
    var
        Log: Codeunit "NRU Log";
        Pub: Codeunit "NRU Pub";
        TP: TestPage "NRU C";
    begin
        Log.Start(905, true);
        TP.OpenEdit();
        Pub.Raise('open');
        if TryClose(TP) then;
        Pub.Raise('after');
        if Log.Get() <> 'open;SUB;Q;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P8B_TestPage_a()
    var
        Log: Codeunit "NRU Log";
        Pub: Codeunit "NRU Pub";
        TP: TestPage "NRU C";
    begin
        Log.Start(906, false);
        TP.OpenEdit();
        Pub.Raise('open');
        if TryClose(TP) then;
        Pub.Raise('after');
        if Log.Get() <> 'open;SUB;Q;after;' then
            Error('OBS %1', Log.Get());
    end;

    [TryFunction]
    local procedure TryN()
    begin
        Page.RunModal(Page::"NRU N");
    end;

    [TryFunction]
    local procedure TryV(var P: Page "NRU C")
    begin
        P.RunModal();
    end;

    [TryFunction]
    local procedure TryClose(var TP: TestPage "NRU C")
    begin
        TP.Close();
    end;

    [ModalPageHandler]
    procedure HN(var P: TestPage "NRU N")
    begin
    end;

    [ModalPageHandler]
    procedure HC(var P: TestPage "NRU C")
    begin
    end;
}

codeunit 65021 "NRU P8C"
{
    Subtype = Test;
    TestPermissions = Disabled;
}
