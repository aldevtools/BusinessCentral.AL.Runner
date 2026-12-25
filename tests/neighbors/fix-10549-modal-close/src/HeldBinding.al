// The cells of the corpus probe PageRunHeldBinding.al (BC 28.5 answers). A cell that differs from BC fails with its log.

table 65002 "NRH Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 65011 "NRH Log"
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

codeunit 65012 "NRH Pub"
{
    procedure Raise(Where: Text)
    var
        Log: Codeunit "NRH Log";
    begin
        Log.Add(Where);
        OnAsk();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAsk()
    begin
    end;
}

codeunit 65013 "NRH Sub"
{
    EventSubscriberInstance = Manual;

    var
        Cell: Integer;

    procedure SetCell(NewCell: Integer)
    begin
        Cell := NewCell;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NRH Pub", 'OnAsk', '', false, false)]
    local procedure Ran()
    var
        Log: Codeunit "NRH Log";
    begin
        if Cell = Log.CurrCell() then
            Log.Add('SUB');
    end;
}

page 65022 "NRH C"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NRH Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    var
        Held: Codeunit "NRH Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NRH Log";
    begin
        Held.SetCell(Log.CurrCell());
        BindSubscription(Held);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRH Log";
    begin
        Log.Add('Q');
        exit(Log.MayClose());
    end;
}

page 65023 "NRH L"
{
    PageType = List;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NRH Row";

    layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } } }

    var
        Held: Codeunit "NRH Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NRH Log";
    begin
        Held.SetCell(Log.CurrCell());
        BindSubscription(Held);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRH Log";
    begin
        Log.Add('Q');
        exit(Log.MayClose());
    end;
}

page 65024 "NRH D"
{
    PageType = StandardDialog;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NRH Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    var
        Held: Codeunit "NRH Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NRH Log";
    begin
        Held.SetCell(Log.CurrCell());
        BindSubscription(Held);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRH Log";
    begin
        Log.Add('Q');
        exit(Log.MayClose());
    end;
}

page 65025 "NRH F"
{
    PageType = ConfirmationDialog;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NRH Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    var
        Held: Codeunit "NRH Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NRH Log";
    begin
        Held.SetCell(Log.CurrCell());
        BindSubscription(Held);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRH Log";
    begin
        Log.Add('Q');
        exit(Log.MayClose());
    end;
}

codeunit 65014 "NRH P7"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NRH Log";

    local procedure Start(Cell: Integer; Refuse: Boolean)
    var
        Row: Record "NRH Row";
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
        Pub: Codeunit "NRH Pub";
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
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(1, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCmtest')]
    procedure P7_C_m_static_test_a()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(2, false);
        Pub.Raise('before');
        Did(TryStaticCm());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_C_m_static_test_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(2, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCmplat')]
    procedure P7_C_m_static_plat_r()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(3, true);
        Pub.Raise('before');
        Did(TryStaticCm());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_C_m_static_plat_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(3, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCmplat')]
    procedure P7_C_m_static_plat_a()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(4, false);
        Pub.Raise('before');
        Did(TryStaticCm());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_C_m_static_plat_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(4, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCmtest')]
    procedure P7_C_m_var_test_r()
    var
        P: Page "NRH C";
        Pub: Codeunit "NRH Pub";
    begin
        Start(5, true);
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
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(5, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCmtest')]
    procedure P7_C_m_var_test_a()
    var
        P: Page "NRH C";
        Pub: Codeunit "NRH Pub";
    begin
        Start(6, false);
        Pub.Raise('before');
        Did(TryVarCm(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_C_m_var_test_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(6, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCmplat')]
    procedure P7_C_m_var_plat_r()
    var
        P: Page "NRH C";
        Pub: Codeunit "NRH Pub";
    begin
        Start(7, true);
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
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(7, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCmplat')]
    procedure P7_C_m_var_plat_a()
    var
        P: Page "NRH C";
        Pub: Codeunit "NRH Pub";
    begin
        Start(8, false);
        Pub.Raise('before');
        Did(TryVarCm(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;SUB;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_C_m_var_plat_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(8, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCrtest')]
    procedure P7_C_r_static_test_r()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(9, true);
        Pub.Raise('before');
        Did(TryStaticCr());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_C_r_static_test_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(9, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCrtest')]
    procedure P7_C_r_static_test_a()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(10, false);
        Pub.Raise('before');
        Did(TryStaticCr());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_C_r_static_test_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(10, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCrplat')]
    procedure P7_C_r_static_plat_r()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(11, true);
        Pub.Raise('before');
        Did(TryStaticCr());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_C_r_static_plat_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(11, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCrplat')]
    procedure P7_C_r_static_plat_a()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(12, false);
        Pub.Raise('before');
        Did(TryStaticCr());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_C_r_static_plat_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(12, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCrtest')]
    procedure P7_C_r_var_test_r()
    var
        P: Page "NRH C";
        Pub: Codeunit "NRH Pub";
    begin
        Start(13, true);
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
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(13, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCrtest')]
    procedure P7_C_r_var_test_a()
    var
        P: Page "NRH C";
        Pub: Codeunit "NRH Pub";
    begin
        Start(14, false);
        Pub.Raise('before');
        Did(TryVarCr(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_C_r_var_test_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(14, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCrplat')]
    procedure P7_C_r_var_plat_r()
    var
        P: Page "NRH C";
        Pub: Codeunit "NRH Pub";
    begin
        Start(15, true);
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
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(15, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCrplat')]
    procedure P7_C_r_var_plat_a()
    var
        P: Page "NRH C";
        Pub: Codeunit "NRH Pub";
    begin
        Start(16, false);
        Pub.Raise('before');
        Did(TryVarCr(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_C_r_var_plat_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(16, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLmtest')]
    procedure P7_L_m_static_test_r()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(17, true);
        Pub.Raise('before');
        Did(TryStaticLm());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_L_m_static_test_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(17, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLmtest')]
    procedure P7_L_m_static_test_a()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(18, false);
        Pub.Raise('before');
        Did(TryStaticLm());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_L_m_static_test_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(18, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLmplat')]
    procedure P7_L_m_static_plat_r()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(19, true);
        Pub.Raise('before');
        Did(TryStaticLm());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_L_m_static_plat_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(19, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLmplat')]
    procedure P7_L_m_static_plat_a()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(20, false);
        Pub.Raise('before');
        Did(TryStaticLm());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_L_m_static_plat_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(20, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLmtest')]
    procedure P7_L_m_var_test_r()
    var
        P: Page "NRH L";
        Pub: Codeunit "NRH Pub";
    begin
        Start(21, true);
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
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(21, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLmtest')]
    procedure P7_L_m_var_test_a()
    var
        P: Page "NRH L";
        Pub: Codeunit "NRH Pub";
    begin
        Start(22, false);
        Pub.Raise('before');
        Did(TryVarLm(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_L_m_var_test_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(22, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLmplat')]
    procedure P7_L_m_var_plat_r()
    var
        P: Page "NRH L";
        Pub: Codeunit "NRH Pub";
    begin
        Start(23, true);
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
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(23, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLmplat')]
    procedure P7_L_m_var_plat_a()
    var
        P: Page "NRH L";
        Pub: Codeunit "NRH Pub";
    begin
        Start(24, false);
        Pub.Raise('before');
        Did(TryVarLm(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;SUB;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_L_m_var_plat_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(24, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLrtest')]
    procedure P7_L_r_static_test_r()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(25, true);
        Pub.Raise('before');
        Did(TryStaticLr());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_L_r_static_test_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(25, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLrtest')]
    procedure P7_L_r_static_test_a()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(26, false);
        Pub.Raise('before');
        Did(TryStaticLr());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_L_r_static_test_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(26, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLrplat')]
    procedure P7_L_r_static_plat_r()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(27, true);
        Pub.Raise('before');
        Did(TryStaticLr());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_L_r_static_plat_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(27, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLrplat')]
    procedure P7_L_r_static_plat_a()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(28, false);
        Pub.Raise('before');
        Did(TryStaticLr());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_L_r_static_plat_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(28, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLrtest')]
    procedure P7_L_r_var_test_r()
    var
        P: Page "NRH L";
        Pub: Codeunit "NRH Pub";
    begin
        Start(29, true);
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
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(29, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLrtest')]
    procedure P7_L_r_var_test_a()
    var
        P: Page "NRH L";
        Pub: Codeunit "NRH Pub";
    begin
        Start(30, false);
        Pub.Raise('before');
        Did(TryVarLr(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_L_r_var_test_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(30, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLrplat')]
    procedure P7_L_r_var_plat_r()
    var
        P: Page "NRH L";
        Pub: Codeunit "NRH Pub";
    begin
        Start(31, true);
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
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(31, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLrplat')]
    procedure P7_L_r_var_plat_a()
    var
        P: Page "NRH L";
        Pub: Codeunit "NRH Pub";
    begin
        Start(32, false);
        Pub.Raise('before');
        Did(TryVarLr(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_L_r_var_plat_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(32, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDmtest')]
    procedure P7_D_m_static_test_r()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(33, true);
        Pub.Raise('before');
        Did(TryStaticDm());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_D_m_static_test_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(33, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDmtest')]
    procedure P7_D_m_static_test_a()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(34, false);
        Pub.Raise('before');
        Did(TryStaticDm());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_D_m_static_test_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(34, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDmplat')]
    procedure P7_D_m_static_plat_r()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(35, true);
        Pub.Raise('before');
        Did(TryStaticDm());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_D_m_static_plat_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(35, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDmplat')]
    procedure P7_D_m_static_plat_a()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(36, false);
        Pub.Raise('before');
        Did(TryStaticDm());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_D_m_static_plat_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(36, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDmtest')]
    procedure P7_D_m_var_test_r()
    var
        P: Page "NRH D";
        Pub: Codeunit "NRH Pub";
    begin
        Start(37, true);
        Pub.Raise('before');
        Did(TryVarDm(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_D_m_var_test_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(37, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDmtest')]
    procedure P7_D_m_var_test_a()
    var
        P: Page "NRH D";
        Pub: Codeunit "NRH Pub";
    begin
        Start(38, false);
        Pub.Raise('before');
        Did(TryVarDm(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_D_m_var_test_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(38, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDmplat')]
    procedure P7_D_m_var_plat_r()
    var
        P: Page "NRH D";
        Pub: Codeunit "NRH Pub";
    begin
        Start(39, true);
        Pub.Raise('before');
        Did(TryVarDm(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;Q;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_D_m_var_plat_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(39, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDmplat')]
    procedure P7_D_m_var_plat_a()
    var
        P: Page "NRH D";
        Pub: Codeunit "NRH Pub";
    begin
        Start(40, false);
        Pub.Raise('before');
        Did(TryVarDm(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;SUB;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_D_m_var_plat_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(40, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDrtest')]
    procedure P7_D_r_static_test_r()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(41, true);
        Pub.Raise('before');
        Did(TryStaticDr());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_D_r_static_test_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(41, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDrtest')]
    procedure P7_D_r_static_test_a()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(42, false);
        Pub.Raise('before');
        Did(TryStaticDr());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_D_r_static_test_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(42, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDrplat')]
    procedure P7_D_r_static_plat_r()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(43, true);
        Pub.Raise('before');
        Did(TryStaticDr());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_D_r_static_plat_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(43, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDrplat')]
    procedure P7_D_r_static_plat_a()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(44, false);
        Pub.Raise('before');
        Did(TryStaticDr());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_D_r_static_plat_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(44, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDrtest')]
    procedure P7_D_r_var_test_r()
    var
        P: Page "NRH D";
        Pub: Codeunit "NRH Pub";
    begin
        Start(45, true);
        Pub.Raise('before');
        Did(TryVarDr(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_D_r_var_test_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(45, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDrtest')]
    procedure P7_D_r_var_test_a()
    var
        P: Page "NRH D";
        Pub: Codeunit "NRH Pub";
    begin
        Start(46, false);
        Pub.Raise('before');
        Did(TryVarDr(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_D_r_var_test_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(46, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDrplat')]
    procedure P7_D_r_var_plat_r()
    var
        P: Page "NRH D";
        Pub: Codeunit "NRH Pub";
    begin
        Start(47, true);
        Pub.Raise('before');
        Did(TryVarDr(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_D_r_var_plat_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(47, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDrplat')]
    procedure P7_D_r_var_plat_a()
    var
        P: Page "NRH D";
        Pub: Codeunit "NRH Pub";
    begin
        Start(48, false);
        Pub.Raise('before');
        Did(TryVarDr(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_D_r_var_plat_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(48, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HFmtest')]
    procedure P7_F_m_static_test_r()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(49, true);
        Pub.Raise('before');
        Did(TryStaticFm());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_F_m_static_test_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(49, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HFmtest')]
    procedure P7_F_m_static_test_a()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(50, false);
        Pub.Raise('before');
        Did(TryStaticFm());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_F_m_static_test_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(50, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HFmplat')]
    procedure P7_F_m_static_plat_r()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(51, true);
        Pub.Raise('before');
        Did(TryStaticFm());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_F_m_static_plat_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(51, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HFmplat')]
    procedure P7_F_m_static_plat_a()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(52, false);
        Pub.Raise('before');
        Did(TryStaticFm());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_F_m_static_plat_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(52, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HFmtest')]
    procedure P7_F_m_var_test_r()
    var
        P: Page "NRH F";
        Pub: Codeunit "NRH Pub";
    begin
        Start(53, true);
        Pub.Raise('before');
        Did(TryVarFm(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_F_m_var_test_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(53, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HFmtest')]
    procedure P7_F_m_var_test_a()
    var
        P: Page "NRH F";
        Pub: Codeunit "NRH Pub";
    begin
        Start(54, false);
        Pub.Raise('before');
        Did(TryVarFm(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_F_m_var_test_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(54, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HFmplat')]
    procedure P7_F_m_var_plat_r()
    var
        P: Page "NRH F";
        Pub: Codeunit "NRH Pub";
    begin
        Start(55, true);
        Pub.Raise('before');
        Did(TryVarFm(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;Q;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_F_m_var_plat_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(55, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HFmplat')]
    procedure P7_F_m_var_plat_a()
    var
        P: Page "NRH F";
        Pub: Codeunit "NRH Pub";
    begin
        Start(56, false);
        Pub.Raise('before');
        Did(TryVarFm(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;SUB;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_F_m_var_plat_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(56, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HFrtest')]
    procedure P7_F_r_static_test_r()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(57, true);
        Pub.Raise('before');
        Did(TryStaticFr());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_F_r_static_test_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(57, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HFrtest')]
    procedure P7_F_r_static_test_a()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(58, false);
        Pub.Raise('before');
        Did(TryStaticFr());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_F_r_static_test_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(58, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HFrplat')]
    procedure P7_F_r_static_plat_r()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(59, true);
        Pub.Raise('before');
        Did(TryStaticFr());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_F_r_static_plat_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(59, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HFrplat')]
    procedure P7_F_r_static_plat_a()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Start(60, false);
        Pub.Raise('before');
        Did(TryStaticFr());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_F_r_static_plat_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(60, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HFrtest')]
    procedure P7_F_r_var_test_r()
    var
        P: Page "NRH F";
        Pub: Codeunit "NRH Pub";
    begin
        Start(61, true);
        Pub.Raise('before');
        Did(TryVarFr(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_F_r_var_test_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(61, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HFrtest')]
    procedure P7_F_r_var_test_a()
    var
        P: Page "NRH F";
        Pub: Codeunit "NRH Pub";
    begin
        Start(62, false);
        Pub.Raise('before');
        Did(TryVarFr(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_F_r_var_test_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(62, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HFrplat')]
    procedure P7_F_r_var_plat_r()
    var
        P: Page "NRH F";
        Pub: Codeunit "NRH Pub";
    begin
        Start(63, true);
        Pub.Raise('before');
        Did(TryVarFr(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_F_r_var_plat_r_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(63, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HFrplat')]
    procedure P7_F_r_var_plat_a()
    var
        P: Page "NRH F";
        Pub: Codeunit "NRH Pub";
    begin
        Start(64, false);
        Pub.Raise('before');
        Did(TryVarFr(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure P7_F_r_var_plat_a_next()
    var
        Pub: Codeunit "NRH Pub";
    begin
        Log.Start(64, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [ModalPageHandler]
    procedure HCmtest(var P: TestPage "NRH C")
    var
        Pub: Codeunit "NRH Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [ModalPageHandler]
    procedure HCmplat(var P: TestPage "NRH C")
    var
        Pub: Codeunit "NRH Pub";
    begin
        Pub.Raise('in');
    end;

    [PageHandler]
    procedure HCrtest(var P: TestPage "NRH C")
    var
        Pub: Codeunit "NRH Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [PageHandler]
    procedure HCrplat(var P: TestPage "NRH C")
    var
        Pub: Codeunit "NRH Pub";
    begin
        Pub.Raise('in');
    end;

    [TryFunction]
    local procedure TryStaticCm()
    begin
        Page.RunModal(Page::"NRH C");
    end;

    [TryFunction]
    local procedure TryStaticCr()
    begin
        Page.Run(Page::"NRH C");
    end;

    [TryFunction]
    local procedure TryVarCm(var P: Page "NRH C")
    begin
        P.RunModal();
    end;

    [TryFunction]
    local procedure TryVarCr(var P: Page "NRH C")
    begin
        P.Run();
    end;

    [ModalPageHandler]
    procedure HLmtest(var P: TestPage "NRH L")
    var
        Pub: Codeunit "NRH Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [ModalPageHandler]
    procedure HLmplat(var P: TestPage "NRH L")
    var
        Pub: Codeunit "NRH Pub";
    begin
        Pub.Raise('in');
    end;

    [PageHandler]
    procedure HLrtest(var P: TestPage "NRH L")
    var
        Pub: Codeunit "NRH Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [PageHandler]
    procedure HLrplat(var P: TestPage "NRH L")
    var
        Pub: Codeunit "NRH Pub";
    begin
        Pub.Raise('in');
    end;

    [TryFunction]
    local procedure TryStaticLm()
    begin
        Page.RunModal(Page::"NRH L");
    end;

    [TryFunction]
    local procedure TryStaticLr()
    begin
        Page.Run(Page::"NRH L");
    end;

    [TryFunction]
    local procedure TryVarLm(var P: Page "NRH L")
    begin
        P.RunModal();
    end;

    [TryFunction]
    local procedure TryVarLr(var P: Page "NRH L")
    begin
        P.Run();
    end;

    [ModalPageHandler]
    procedure HDmtest(var P: TestPage "NRH D")
    var
        Pub: Codeunit "NRH Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [ModalPageHandler]
    procedure HDmplat(var P: TestPage "NRH D")
    var
        Pub: Codeunit "NRH Pub";
    begin
        Pub.Raise('in');
    end;

    [PageHandler]
    procedure HDrtest(var P: TestPage "NRH D")
    var
        Pub: Codeunit "NRH Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [PageHandler]
    procedure HDrplat(var P: TestPage "NRH D")
    var
        Pub: Codeunit "NRH Pub";
    begin
        Pub.Raise('in');
    end;

    [TryFunction]
    local procedure TryStaticDm()
    begin
        Page.RunModal(Page::"NRH D");
    end;

    [TryFunction]
    local procedure TryStaticDr()
    begin
        Page.Run(Page::"NRH D");
    end;

    [TryFunction]
    local procedure TryVarDm(var P: Page "NRH D")
    begin
        P.RunModal();
    end;

    [TryFunction]
    local procedure TryVarDr(var P: Page "NRH D")
    begin
        P.Run();
    end;

    [ModalPageHandler]
    procedure HFmtest(var P: TestPage "NRH F")
    var
        Pub: Codeunit "NRH Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [ModalPageHandler]
    procedure HFmplat(var P: TestPage "NRH F")
    var
        Pub: Codeunit "NRH Pub";
    begin
        Pub.Raise('in');
    end;

    [PageHandler]
    procedure HFrtest(var P: TestPage "NRH F")
    var
        Pub: Codeunit "NRH Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [PageHandler]
    procedure HFrplat(var P: TestPage "NRH F")
    var
        Pub: Codeunit "NRH Pub";
    begin
        Pub.Raise('in');
    end;

    [TryFunction]
    local procedure TryStaticFm()
    begin
        Page.RunModal(Page::"NRH F");
    end;

    [TryFunction]
    local procedure TryStaticFr()
    begin
        Page.Run(Page::"NRH F");
    end;

    [TryFunction]
    local procedure TryVarFm(var P: Page "NRH F")
    begin
        P.RunModal();
    end;

    [TryFunction]
    local procedure TryVarFr(var P: Page "NRH F")
    begin
        P.Run();
    end;
}
