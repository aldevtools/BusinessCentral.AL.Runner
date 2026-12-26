// The cells of the corpus probe PageRunHeldBindingEnds.al (BC 28.5 answers). A cell that differs from BC fails with its log.

table 65004 "NRE Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 65022 "NRE Log"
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

codeunit 65023 "NRE Pub"
{
    procedure Raise(Where: Text)
    var
        Log: Codeunit "NRE Log";
    begin
        Log.Add(Where);
        OnAsk();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAsk()
    begin
    end;
}

codeunit 65024 "NRE Sub"
{
    EventSubscriberInstance = Manual;

    var
        Cell: Integer;

    procedure SetCell(NewCell: Integer)
    begin
        Cell := NewCell;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NRE Pub", 'OnAsk', '', false, false)]
    local procedure Ran()
    var
        Log: Codeunit "NRE Log";
    begin
        if Cell = Log.CurrCell() then
            Log.Add('SUB');
    end;
}

page 65031 "NRE C"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NRE Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; }  } }

    var
        Held: Codeunit "NRE Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NRE Log";
    begin
        Held.SetCell(Log.CurrCell());
        BindSubscription(Held);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRE Log";
    begin
        Log.Add('Q');
        exit(Log.MayClose());
    end;
}

page 65032 "NRE L"
{
    PageType = List;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NRE Row";

    layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { ApplicationArea = All; } }  } }

    var
        Held: Codeunit "NRE Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NRE Log";
    begin
        Held.SetCell(Log.CurrCell());
        BindSubscription(Held);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRE Log";
    begin
        Log.Add('Q');
        exit(Log.MayClose());
    end;
}

page 65033 "NRE E"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NRE Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; }  } }

    var
        Held: Codeunit "NRE Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NRE Log";
    begin
        Held.SetCell(Log.CurrCell());
        BindSubscription(Held);
        if Log.CurrCell() mod 2 = 0 then
            Error('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRE Log";
    begin
        Log.Add('Q');
        exit(Log.MayClose());
    end;
}

page 65034 "NRE Doc"
{
    PageType = Document;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NRE Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; }  } }

    var
        Held: Codeunit "NRE Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NRE Log";
    begin
        Held.SetCell(Log.CurrCell());
        BindSubscription(Held);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRE Log";
    begin
        Log.Add('Q');
        exit(Log.MayClose());
    end;
}

page 65035 "NRE Ws"
{
    PageType = Worksheet;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NRE Row";

    layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { ApplicationArea = All; } }  } }

    var
        Held: Codeunit "NRE Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NRE Log";
    begin
        Held.SetCell(Log.CurrCell());
        BindSubscription(Held);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRE Log";
    begin
        Log.Add('Q');
        exit(Log.MayClose());
    end;
}

page 65036 "NRE Lp"
{
    PageType = ListPlus;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NRE Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; }  } }

    var
        Held: Codeunit "NRE Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NRE Log";
    begin
        Held.SetCell(Log.CurrCell());
        BindSubscription(Held);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRE Log";
    begin
        Log.Add('Q');
        exit(Log.MayClose());
    end;
}

page 65037 "NRE Part"
{
    PageType = CardPart;
    SourceTable = "NRE Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }

    var
        Held: Codeunit "NRE Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NRE Log";
    begin
        Held.SetCell(Log.CurrCell());
        BindSubscription(Held);
    end;
}

page 65038 "NRE H"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NRE Row";

    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } part(PartCtl; "NRE Part") { ApplicationArea = All; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NRE Log";
    begin
        Log.Add('Q');
        exit(Log.MayClose());
    end;
}

page 65039 "NRE Opener"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;

    actions { area(Processing) {
        action(OpenC) { ApplicationArea = All; RunObject = page "NRE C"; }
        action(OpenL) { ApplicationArea = All; RunObject = page "NRE L"; }
    } }
}

codeunit 65025 "NRE P7"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NRE Log";

    local procedure Start(Cell: Integer; Refuse: Boolean)
    var
        Row: Record "NRE Row";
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
    [HandlerFunctions('HLmok')]
    procedure OK_L_m_static_ok_r()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(1, true);
        Pub.Raise('before');
        Did(TryLmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure OK_L_m_static_ok_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(1, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCmerr')]
    procedure ERR_C_m_static_err_r()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(3, true);
        Pub.Raise('before');
        Did(TryCmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;No/Dialog;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure ERR_C_m_static_err_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(3, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HHmplat')]
    procedure PART_H_m_static_plat_r()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(5, true);
        Pub.Raise('before');
        Did(TryHmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure PART_H_m_static_plat_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(5, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HHmtest')]
    procedure PART_H_m_static_test_r()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(7, true);
        Pub.Raise('before');
        Did(TryHmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure PART_H_m_static_test_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(7, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDocmplat')]
    procedure TYPE_Doc_m_static_plat_r()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(9, true);
        Pub.Raise('before');
        Did(TryDocmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Doc_m_static_plat_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(9, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDocmtest')]
    procedure TYPE_Doc_m_static_test_r()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(11, true);
        Pub.Raise('before');
        Did(TryDocmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Doc_m_static_test_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(11, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HWsmplat')]
    procedure TYPE_Ws_m_static_plat_r()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(13, true);
        Pub.Raise('before');
        Did(TryWsmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Ws_m_static_plat_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(13, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HWsmtest')]
    procedure TYPE_Ws_m_static_test_r()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(15, true);
        Pub.Raise('before');
        Did(TryWsmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Ws_m_static_test_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(15, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLpmplat')]
    procedure TYPE_Lp_m_static_plat_r()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(17, true);
        Pub.Raise('before');
        Did(TryLpmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Lp_m_static_plat_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(17, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLpmtest')]
    procedure TYPE_Lp_m_static_test_r()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(19, true);
        Pub.Raise('before');
        Did(TryLpmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Lp_m_static_test_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(19, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLrok')]
    procedure OK_L_r_static_ok_r()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(21, true);
        Pub.Raise('before');
        Did(TryLrstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure OK_L_r_static_ok_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(21, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCrerr')]
    procedure ERR_C_r_static_err_r()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(23, true);
        Pub.Raise('before');
        Did(TryCrstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;No/Dialog;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure ERR_C_r_static_err_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(23, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HHrplat')]
    procedure PART_H_r_static_plat_r()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(25, true);
        Pub.Raise('before');
        Did(TryHrstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure PART_H_r_static_plat_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(25, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HHrtest')]
    procedure PART_H_r_static_test_r()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(27, true);
        Pub.Raise('before');
        Did(TryHrstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure PART_H_r_static_test_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(27, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDocrplat')]
    procedure TYPE_Doc_r_static_plat_r()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(29, true);
        Pub.Raise('before');
        Did(TryDocrstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Doc_r_static_plat_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(29, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDocrtest')]
    procedure TYPE_Doc_r_static_test_r()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(31, true);
        Pub.Raise('before');
        Did(TryDocrstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Doc_r_static_test_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(31, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HWsrplat')]
    procedure TYPE_Ws_r_static_plat_r()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(33, true);
        Pub.Raise('before');
        Did(TryWsrstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Ws_r_static_plat_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(33, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HWsrtest')]
    procedure TYPE_Ws_r_static_test_r()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(35, true);
        Pub.Raise('before');
        Did(TryWsrstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Ws_r_static_test_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(35, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLprplat')]
    procedure TYPE_Lp_r_static_plat_r()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(37, true);
        Pub.Raise('before');
        Did(TryLprstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Lp_r_static_plat_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(37, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLprtest')]
    procedure TYPE_Lp_r_static_test_r()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(39, true);
        Pub.Raise('before');
        Did(TryLprstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/FormCloseNotAllowed;after;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Lp_r_static_test_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(39, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLmok')]
    procedure OK_L_m_static_ok_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(41, false);
        Pub.Raise('before');
        Did(TryLmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure OK_L_m_static_ok_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(41, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCmerr')]
    procedure ERR_C_m_static_err_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(43, false);
        Pub.Raise('before');
        Did(TryCmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;No/Dialog;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure ERR_C_m_static_err_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(43, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HHmplat')]
    procedure PART_H_m_static_plat_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(45, false);
        Pub.Raise('before');
        Did(TryHmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure PART_H_m_static_plat_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(45, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HHmtest')]
    procedure PART_H_m_static_test_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(47, false);
        Pub.Raise('before');
        Did(TryHmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure PART_H_m_static_test_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(47, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDocmplat')]
    procedure TYPE_Doc_m_static_plat_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(49, false);
        Pub.Raise('before');
        Did(TryDocmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Doc_m_static_plat_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(49, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDocmtest')]
    procedure TYPE_Doc_m_static_test_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(51, false);
        Pub.Raise('before');
        Did(TryDocmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Doc_m_static_test_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(51, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HWsmplat')]
    procedure TYPE_Ws_m_static_plat_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(53, false);
        Pub.Raise('before');
        Did(TryWsmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Ws_m_static_plat_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(53, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HWsmtest')]
    procedure TYPE_Ws_m_static_test_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(55, false);
        Pub.Raise('before');
        Did(TryWsmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Ws_m_static_test_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(55, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLpmplat')]
    procedure TYPE_Lp_m_static_plat_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(57, false);
        Pub.Raise('before');
        Did(TryLpmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Lp_m_static_plat_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(57, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLpmtest')]
    procedure TYPE_Lp_m_static_test_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(59, false);
        Pub.Raise('before');
        Did(TryLpmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Lp_m_static_test_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(59, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLrok')]
    procedure OK_L_r_static_ok_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(61, false);
        Pub.Raise('before');
        Did(TryLrstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure OK_L_r_static_ok_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(61, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCrerr')]
    procedure ERR_C_r_static_err_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(63, false);
        Pub.Raise('before');
        Did(TryCrstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;No/Dialog;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure ERR_C_r_static_err_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(63, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HHrplat')]
    procedure PART_H_r_static_plat_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(65, false);
        Pub.Raise('before');
        Did(TryHrstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure PART_H_r_static_plat_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(65, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HHrtest')]
    procedure PART_H_r_static_test_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(67, false);
        Pub.Raise('before');
        Did(TryHrstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure PART_H_r_static_test_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(67, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDocrplat')]
    procedure TYPE_Doc_r_static_plat_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(69, false);
        Pub.Raise('before');
        Did(TryDocrstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Doc_r_static_plat_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(69, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDocrtest')]
    procedure TYPE_Doc_r_static_test_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(71, false);
        Pub.Raise('before');
        Did(TryDocrstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Doc_r_static_test_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(71, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HWsrplat')]
    procedure TYPE_Ws_r_static_plat_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(73, false);
        Pub.Raise('before');
        Did(TryWsrstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Ws_r_static_plat_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(73, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HWsrtest')]
    procedure TYPE_Ws_r_static_test_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(75, false);
        Pub.Raise('before');
        Did(TryWsrstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Ws_r_static_test_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(75, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLprplat')]
    procedure TYPE_Lp_r_static_plat_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(77, false);
        Pub.Raise('before');
        Did(TryLprstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Lp_r_static_plat_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(77, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLprtest')]
    procedure TYPE_Lp_r_static_test_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(79, false);
        Pub.Raise('before');
        Did(TryLprstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Lp_r_static_test_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(79, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure OPENERR_E_m_static_none_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(80, false);
        Pub.Raise('before');
        Did(TryEmstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;No/MissingUIHandler;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure OPENERR_E_m_static_none_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(80, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure OPENERR_E_r_static_none_a()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Start(82, false);
        Pub.Raise('before');
        Did(TryErstatic());
        Pub.Raise('after');
        if Log.Get() <> 'before;No/MissingUIHandler;after;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure OPENERR_E_r_static_none_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(82, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLmok')]
    procedure OK_L_m_var_ok_r()
    var
        P: Page "NRE L";
        Pub: Codeunit "NRE Pub";
    begin
        Start(83, true);
        Pub.Raise('before');
        Did(TryLmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;Q;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure OK_L_m_var_ok_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(83, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCmerr')]
    procedure ERR_C_m_var_err_r()
    var
        P: Page "NRE C";
        Pub: Codeunit "NRE Pub";
    begin
        Start(85, true);
        Pub.Raise('before');
        Did(TryCmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;No/Dialog;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure ERR_C_m_var_err_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(85, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HHmplat')]
    procedure PART_H_m_var_plat_r()
    var
        P: Page "NRE H";
        Pub: Codeunit "NRE Pub";
    begin
        Start(87, true);
        Pub.Raise('before');
        Did(TryHmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;Q;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure PART_H_m_var_plat_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(87, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HHmtest')]
    procedure PART_H_m_var_test_r()
    var
        P: Page "NRE H";
        Pub: Codeunit "NRE Pub";
    begin
        Start(89, true);
        Pub.Raise('before');
        Did(TryHmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure PART_H_m_var_test_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(89, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDocmplat')]
    procedure TYPE_Doc_m_var_plat_r()
    var
        P: Page "NRE Doc";
        Pub: Codeunit "NRE Pub";
    begin
        Start(91, true);
        Pub.Raise('before');
        Did(TryDocmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;Q;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Doc_m_var_plat_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(91, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDocmtest')]
    procedure TYPE_Doc_m_var_test_r()
    var
        P: Page "NRE Doc";
        Pub: Codeunit "NRE Pub";
    begin
        Start(93, true);
        Pub.Raise('before');
        Did(TryDocmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Doc_m_var_test_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(93, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HWsmplat')]
    procedure TYPE_Ws_m_var_plat_r()
    var
        P: Page "NRE Ws";
        Pub: Codeunit "NRE Pub";
    begin
        Start(95, true);
        Pub.Raise('before');
        Did(TryWsmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;Q;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Ws_m_var_plat_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(95, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HWsmtest')]
    procedure TYPE_Ws_m_var_test_r()
    var
        P: Page "NRE Ws";
        Pub: Codeunit "NRE Pub";
    begin
        Start(97, true);
        Pub.Raise('before');
        Did(TryWsmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Ws_m_var_test_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(97, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLpmplat')]
    procedure TYPE_Lp_m_var_plat_r()
    var
        P: Page "NRE Lp";
        Pub: Codeunit "NRE Pub";
    begin
        Start(99, true);
        Pub.Raise('before');
        Did(TryLpmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;Q;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Lp_m_var_plat_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(99, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLpmtest')]
    procedure TYPE_Lp_m_var_test_r()
    var
        P: Page "NRE Lp";
        Pub: Codeunit "NRE Pub";
    begin
        Start(101, true);
        Pub.Raise('before');
        Did(TryLpmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Lp_m_var_test_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(101, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLrok')]
    procedure OK_L_r_var_ok_r()
    var
        P: Page "NRE L";
        Pub: Codeunit "NRE Pub";
    begin
        Start(103, true);
        Pub.Raise('before');
        Did(TryLrvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure OK_L_r_var_ok_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(103, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCrerr')]
    procedure ERR_C_r_var_err_r()
    var
        P: Page "NRE C";
        Pub: Codeunit "NRE Pub";
    begin
        Start(105, true);
        Pub.Raise('before');
        Did(TryCrvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;No/Dialog;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure ERR_C_r_var_err_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(105, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HHrplat')]
    procedure PART_H_r_var_plat_r()
    var
        P: Page "NRE H";
        Pub: Codeunit "NRE Pub";
    begin
        Start(107, true);
        Pub.Raise('before');
        Did(TryHrvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure PART_H_r_var_plat_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(107, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HHrtest')]
    procedure PART_H_r_var_test_r()
    var
        P: Page "NRE H";
        Pub: Codeunit "NRE Pub";
    begin
        Start(109, true);
        Pub.Raise('before');
        Did(TryHrvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure PART_H_r_var_test_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(109, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDocrplat')]
    procedure TYPE_Doc_r_var_plat_r()
    var
        P: Page "NRE Doc";
        Pub: Codeunit "NRE Pub";
    begin
        Start(111, true);
        Pub.Raise('before');
        Did(TryDocrvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Doc_r_var_plat_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(111, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDocrtest')]
    procedure TYPE_Doc_r_var_test_r()
    var
        P: Page "NRE Doc";
        Pub: Codeunit "NRE Pub";
    begin
        Start(113, true);
        Pub.Raise('before');
        Did(TryDocrvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Doc_r_var_test_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(113, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HWsrplat')]
    procedure TYPE_Ws_r_var_plat_r()
    var
        P: Page "NRE Ws";
        Pub: Codeunit "NRE Pub";
    begin
        Start(115, true);
        Pub.Raise('before');
        Did(TryWsrvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Ws_r_var_plat_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(115, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HWsrtest')]
    procedure TYPE_Ws_r_var_test_r()
    var
        P: Page "NRE Ws";
        Pub: Codeunit "NRE Pub";
    begin
        Start(117, true);
        Pub.Raise('before');
        Did(TryWsrvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Ws_r_var_test_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(117, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLprplat')]
    procedure TYPE_Lp_r_var_plat_r()
    var
        P: Page "NRE Lp";
        Pub: Codeunit "NRE Pub";
    begin
        Start(119, true);
        Pub.Raise('before');
        Did(TryLprvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Lp_r_var_plat_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(119, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLprtest')]
    procedure TYPE_Lp_r_var_test_r()
    var
        P: Page "NRE Lp";
        Pub: Codeunit "NRE Pub";
    begin
        Start(121, true);
        Pub.Raise('before');
        Did(TryLprvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Lp_r_var_test_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(121, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLmok')]
    procedure OK_L_m_var_ok_a()
    var
        P: Page "NRE L";
        Pub: Codeunit "NRE Pub";
    begin
        Start(123, false);
        Pub.Raise('before');
        Did(TryLmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/;after;SUB;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure OK_L_m_var_ok_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(123, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCmerr')]
    procedure ERR_C_m_var_err_a()
    var
        P: Page "NRE C";
        Pub: Codeunit "NRE Pub";
    begin
        Start(125, false);
        Pub.Raise('before');
        Did(TryCmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;No/Dialog;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure ERR_C_m_var_err_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(125, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HHmplat')]
    procedure PART_H_m_var_plat_a()
    var
        P: Page "NRE H";
        Pub: Codeunit "NRE Pub";
    begin
        Start(127, false);
        Pub.Raise('before');
        Did(TryHmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;SUB;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure PART_H_m_var_plat_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(127, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HHmtest')]
    procedure PART_H_m_var_test_a()
    var
        P: Page "NRE H";
        Pub: Codeunit "NRE Pub";
    begin
        Start(129, false);
        Pub.Raise('before');
        Did(TryHmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure PART_H_m_var_test_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(129, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDocmplat')]
    procedure TYPE_Doc_m_var_plat_a()
    var
        P: Page "NRE Doc";
        Pub: Codeunit "NRE Pub";
    begin
        Start(131, false);
        Pub.Raise('before');
        Did(TryDocmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;SUB;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Doc_m_var_plat_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(131, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDocmtest')]
    procedure TYPE_Doc_m_var_test_a()
    var
        P: Page "NRE Doc";
        Pub: Codeunit "NRE Pub";
    begin
        Start(133, false);
        Pub.Raise('before');
        Did(TryDocmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Doc_m_var_test_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(133, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HWsmplat')]
    procedure TYPE_Ws_m_var_plat_a()
    var
        P: Page "NRE Ws";
        Pub: Codeunit "NRE Pub";
    begin
        Start(135, false);
        Pub.Raise('before');
        Did(TryWsmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;SUB;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Ws_m_var_plat_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(135, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HWsmtest')]
    procedure TYPE_Ws_m_var_test_a()
    var
        P: Page "NRE Ws";
        Pub: Codeunit "NRE Pub";
    begin
        Start(137, false);
        Pub.Raise('before');
        Did(TryWsmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Ws_m_var_test_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(137, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLpmplat')]
    procedure TYPE_Lp_m_var_plat_a()
    var
        P: Page "NRE Lp";
        Pub: Codeunit "NRE Pub";
    begin
        Start(139, false);
        Pub.Raise('before');
        Did(TryLpmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;SUB;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Lp_m_var_plat_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(139, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLpmtest')]
    procedure TYPE_Lp_m_var_test_a()
    var
        P: Page "NRE Lp";
        Pub: Codeunit "NRE Pub";
    begin
        Start(141, false);
        Pub.Raise('before');
        Did(TryLpmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;No/TestCodeUnit;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Lp_m_var_test_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(141, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLrok')]
    procedure OK_L_r_var_ok_a()
    var
        P: Page "NRE L";
        Pub: Codeunit "NRE Pub";
    begin
        Start(143, false);
        Pub.Raise('before');
        Did(TryLrvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure OK_L_r_var_ok_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(143, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCrerr')]
    procedure ERR_C_r_var_err_a()
    var
        P: Page "NRE C";
        Pub: Codeunit "NRE Pub";
    begin
        Start(145, false);
        Pub.Raise('before');
        Did(TryCrvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;No/Dialog;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure ERR_C_r_var_err_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(145, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HHrplat')]
    procedure PART_H_r_var_plat_a()
    var
        P: Page "NRE H";
        Pub: Codeunit "NRE Pub";
    begin
        Start(147, false);
        Pub.Raise('before');
        Did(TryHrvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure PART_H_r_var_plat_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(147, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HHrtest')]
    procedure PART_H_r_var_test_a()
    var
        P: Page "NRE H";
        Pub: Codeunit "NRE Pub";
    begin
        Start(149, false);
        Pub.Raise('before');
        Did(TryHrvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure PART_H_r_var_test_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(149, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDocrplat')]
    procedure TYPE_Doc_r_var_plat_a()
    var
        P: Page "NRE Doc";
        Pub: Codeunit "NRE Pub";
    begin
        Start(151, false);
        Pub.Raise('before');
        Did(TryDocrvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Doc_r_var_plat_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(151, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HDocrtest')]
    procedure TYPE_Doc_r_var_test_a()
    var
        P: Page "NRE Doc";
        Pub: Codeunit "NRE Pub";
    begin
        Start(153, false);
        Pub.Raise('before');
        Did(TryDocrvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Doc_r_var_test_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(153, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HWsrplat')]
    procedure TYPE_Ws_r_var_plat_a()
    var
        P: Page "NRE Ws";
        Pub: Codeunit "NRE Pub";
    begin
        Start(155, false);
        Pub.Raise('before');
        Did(TryWsrvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Ws_r_var_plat_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(155, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HWsrtest')]
    procedure TYPE_Ws_r_var_test_a()
    var
        P: Page "NRE Ws";
        Pub: Codeunit "NRE Pub";
    begin
        Start(157, false);
        Pub.Raise('before');
        Did(TryWsrvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Ws_r_var_test_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(157, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLprplat')]
    procedure TYPE_Lp_r_var_plat_a()
    var
        P: Page "NRE Lp";
        Pub: Codeunit "NRE Pub";
    begin
        Start(159, false);
        Pub.Raise('before');
        Did(TryLprvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Lp_r_var_plat_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(159, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLprtest')]
    procedure TYPE_Lp_r_var_test_a()
    var
        P: Page "NRE Lp";
        Pub: Codeunit "NRE Pub";
    begin
        Start(161, false);
        Pub.Raise('before');
        Did(TryLprvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TYPE_Lp_r_var_test_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(161, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure OPENERR_E_m_var_none_a()
    var
        P: Page "NRE E";
        Pub: Codeunit "NRE Pub";
    begin
        Start(162, false);
        Pub.Raise('before');
        Did(TryEmvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;No/MissingUIHandler;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure OPENERR_E_m_var_none_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(162, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure OPENERR_E_r_var_none_a()
    var
        P: Page "NRE E";
        Pub: Codeunit "NRE Pub";
    begin
        Start(164, false);
        Pub.Raise('before');
        Did(TryErvar(P));
        Pub.Raise('after');
        Clear(P);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;No/MissingUIHandler;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure OPENERR_E_r_var_none_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(164, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCrplat')]
    procedure RO_C_plat_r()
    var
        O: TestPage "NRE Opener";
        Pub: Codeunit "NRE Pub";
    begin
        Start(165, true);
        Pub.Raise('before');
        O.OpenEdit();
        Did(TryActC(O));
        Pub.Raise('after');
        O.Close();
        Pub.Raise('closed opener');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;closed opener;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure RO_C_plat_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(165, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCrplat')]
    procedure RO_C_plat_a()
    var
        O: TestPage "NRE Opener";
        Pub: Codeunit "NRE Pub";
    begin
        Start(167, false);
        Pub.Raise('before');
        O.OpenEdit();
        Did(TryActC(O));
        Pub.Raise('after');
        O.Close();
        Pub.Raise('closed opener');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;closed opener;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure RO_C_plat_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(167, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCrtest')]
    procedure RO_C_test_r()
    var
        O: TestPage "NRE Opener";
        Pub: Codeunit "NRE Pub";
    begin
        Start(169, true);
        Pub.Raise('before');
        O.OpenEdit();
        Did(TryActC(O));
        Pub.Raise('after');
        O.Close();
        Pub.Raise('closed opener');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/FormCloseNotAllowed;after;SUB;closed opener;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure RO_C_test_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(169, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HCrtest')]
    procedure RO_C_test_a()
    var
        O: TestPage "NRE Opener";
        Pub: Codeunit "NRE Pub";
    begin
        Start(171, false);
        Pub.Raise('before');
        O.OpenEdit();
        Did(TryActC(O));
        Pub.Raise('after');
        O.Close();
        Pub.Raise('closed opener');
        if Log.Get() <> 'before;in;SUB;Q;closed;Yes/;after;closed opener;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure RO_C_test_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(171, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_C_open_r()
    var
        T: TestPage "NRE C";
        Pub: Codeunit "NRE Pub";
    begin
        Start(173, true);
        Pub.Raise('before');
        T.OpenEdit();
        Pub.Raise('open');
        Did(TryCloseC(T));
        Pub.Raise('after');
        Clear(T);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;open;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_C_open_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(173, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_C_trapvar_r()
    var
        T: TestPage "NRE C";
        P: Page "NRE C";
        Pub: Codeunit "NRE Pub";
    begin
        Start(175, true);
        Pub.Raise('before');
        T.Trap();
        P.Run();
        Pub.Raise('open');
        Did(TryCloseC(T));
        Pub.Raise('after');
        Clear(T);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;open;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_C_trapvar_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(175, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_C_trapstatic_r()
    var
        T: TestPage "NRE C";
        Pub: Codeunit "NRE Pub";
    begin
        Start(177, true);
        Pub.Raise('before');
        T.Trap();
        Page.Run(Page::"NRE C");
        Pub.Raise('open');
        Did(TryCloseC(T));
        Pub.Raise('after');
        Clear(T);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;open;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_C_trapstatic_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(177, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_C_open_a()
    var
        T: TestPage "NRE C";
        Pub: Codeunit "NRE Pub";
    begin
        Start(179, false);
        Pub.Raise('before');
        T.OpenEdit();
        Pub.Raise('open');
        Did(TryCloseC(T));
        Pub.Raise('after');
        Clear(T);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;open;SUB;Q;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_C_open_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(179, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_C_trapvar_a()
    var
        T: TestPage "NRE C";
        P: Page "NRE C";
        Pub: Codeunit "NRE Pub";
    begin
        Start(181, false);
        Pub.Raise('before');
        T.Trap();
        P.Run();
        Pub.Raise('open');
        Did(TryCloseC(T));
        Pub.Raise('after');
        Clear(T);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;open;SUB;Q;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_C_trapvar_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(181, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_C_trapstatic_a()
    var
        T: TestPage "NRE C";
        Pub: Codeunit "NRE Pub";
    begin
        Start(183, false);
        Pub.Raise('before');
        T.Trap();
        Page.Run(Page::"NRE C");
        Pub.Raise('open');
        Did(TryCloseC(T));
        Pub.Raise('after');
        Clear(T);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;open;SUB;Q;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_C_trapstatic_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(183, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLrplat')]
    procedure RO_L_plat_r()
    var
        O: TestPage "NRE Opener";
        Pub: Codeunit "NRE Pub";
    begin
        Start(185, true);
        Pub.Raise('before');
        O.OpenEdit();
        Did(TryActL(O));
        Pub.Raise('after');
        O.Close();
        Pub.Raise('closed opener');
        if Log.Get() <> 'before;in;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;closed opener;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure RO_L_plat_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(185, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLrplat')]
    procedure RO_L_plat_a()
    var
        O: TestPage "NRE Opener";
        Pub: Codeunit "NRE Pub";
    begin
        Start(187, false);
        Pub.Raise('before');
        O.OpenEdit();
        Did(TryActL(O));
        Pub.Raise('after');
        O.Close();
        Pub.Raise('closed opener');
        if Log.Get() <> 'before;in;SUB;Q;Yes/;after;closed opener;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure RO_L_plat_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(187, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLrtest')]
    procedure RO_L_test_r()
    var
        O: TestPage "NRE Opener";
        Pub: Codeunit "NRE Pub";
    begin
        Start(189, true);
        Pub.Raise('before');
        O.OpenEdit();
        Did(TryActL(O));
        Pub.Raise('after');
        O.Close();
        Pub.Raise('closed opener');
        if Log.Get() <> 'before;in;SUB;Q;closed;SUB;Yes/FormCloseNotAllowed;after;SUB;closed opener;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure RO_L_test_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(189, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HLrtest')]
    procedure RO_L_test_a()
    var
        O: TestPage "NRE Opener";
        Pub: Codeunit "NRE Pub";
    begin
        Start(191, false);
        Pub.Raise('before');
        O.OpenEdit();
        Did(TryActL(O));
        Pub.Raise('after');
        O.Close();
        Pub.Raise('closed opener');
        if Log.Get() <> 'before;in;SUB;Q;closed;Yes/;after;closed opener;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure RO_L_test_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(191, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_L_open_r()
    var
        T: TestPage "NRE L";
        Pub: Codeunit "NRE Pub";
    begin
        Start(193, true);
        Pub.Raise('before');
        T.OpenEdit();
        Pub.Raise('open');
        Did(TryCloseL(T));
        Pub.Raise('after');
        Clear(T);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;open;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_L_open_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(193, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_L_trapvar_r()
    var
        T: TestPage "NRE L";
        P: Page "NRE L";
        Pub: Codeunit "NRE Pub";
    begin
        Start(195, true);
        Pub.Raise('before');
        T.Trap();
        P.Run();
        Pub.Raise('open');
        Did(TryCloseL(T));
        Pub.Raise('after');
        Clear(T);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;open;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_L_trapvar_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(195, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_L_trapstatic_r()
    var
        T: TestPage "NRE L";
        Pub: Codeunit "NRE Pub";
    begin
        Start(197, true);
        Pub.Raise('before');
        T.Trap();
        Page.Run(Page::"NRE L");
        Pub.Raise('open');
        Did(TryCloseL(T));
        Pub.Raise('after');
        Clear(T);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;open;SUB;Q;Yes/FormCloseNotAllowed;after;SUB;cleared;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_L_trapstatic_r_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(197, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;SUB;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_L_open_a()
    var
        T: TestPage "NRE L";
        Pub: Codeunit "NRE Pub";
    begin
        Start(199, false);
        Pub.Raise('before');
        T.OpenEdit();
        Pub.Raise('open');
        Did(TryCloseL(T));
        Pub.Raise('after');
        Clear(T);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;open;SUB;Q;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_L_open_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(199, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_L_trapvar_a()
    var
        T: TestPage "NRE L";
        P: Page "NRE L";
        Pub: Codeunit "NRE Pub";
    begin
        Start(201, false);
        Pub.Raise('before');
        T.Trap();
        P.Run();
        Pub.Raise('open');
        Did(TryCloseL(T));
        Pub.Raise('after');
        Clear(T);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;open;SUB;Q;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_L_trapvar_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(201, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_L_trapstatic_a()
    var
        T: TestPage "NRE L";
        Pub: Codeunit "NRE Pub";
    begin
        Start(203, false);
        Pub.Raise('before');
        T.Trap();
        Page.Run(Page::"NRE L");
        Pub.Raise('open');
        Did(TryCloseL(T));
        Pub.Raise('after');
        Clear(T);
        Pub.Raise('cleared');
        if Log.Get() <> 'before;open;SUB;Q;Yes/;after;cleared;' then
            Error('OBS %1', Log.Get());
    end;

    [Test]
    procedure TP_L_trapstatic_a_next()
    var
        Pub: Codeunit "NRE Pub";
    begin
        Log.Start(203, false);
        Pub.Raise('next');
        if Log.Get() <> 'next;' then
            Error('OBS %1', Log.Get());
    end;

    [ModalPageHandler]
    procedure HLmok(var P: TestPage "NRE L")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
        P.OK().Invoke();
        Pub.Raise('closed');
    end;

    [TryFunction]
    local procedure TryLmstatic()
    begin
        Page.RunModal(Page::"NRE L");
    end;

    [ModalPageHandler]
    procedure HCmerr(var P: TestPage "NRE C")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
        Error('handler');
    end;

    [TryFunction]
    local procedure TryCmstatic()
    begin
        Page.RunModal(Page::"NRE C");
    end;

    [ModalPageHandler]
    procedure HHmplat(var P: TestPage "NRE H")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
    end;

    [TryFunction]
    local procedure TryHmstatic()
    begin
        Page.RunModal(Page::"NRE H");
    end;

    [ModalPageHandler]
    procedure HHmtest(var P: TestPage "NRE H")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [ModalPageHandler]
    procedure HDocmplat(var P: TestPage "NRE Doc")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
    end;

    [TryFunction]
    local procedure TryDocmstatic()
    begin
        Page.RunModal(Page::"NRE Doc");
    end;

    [ModalPageHandler]
    procedure HDocmtest(var P: TestPage "NRE Doc")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [ModalPageHandler]
    procedure HWsmplat(var P: TestPage "NRE Ws")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
    end;

    [TryFunction]
    local procedure TryWsmstatic()
    begin
        Page.RunModal(Page::"NRE Ws");
    end;

    [ModalPageHandler]
    procedure HWsmtest(var P: TestPage "NRE Ws")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [ModalPageHandler]
    procedure HLpmplat(var P: TestPage "NRE Lp")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
    end;

    [TryFunction]
    local procedure TryLpmstatic()
    begin
        Page.RunModal(Page::"NRE Lp");
    end;

    [ModalPageHandler]
    procedure HLpmtest(var P: TestPage "NRE Lp")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [PageHandler]
    procedure HLrok(var P: TestPage "NRE L")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
        P.OK().Invoke();
        Pub.Raise('closed');
    end;

    [TryFunction]
    local procedure TryLrstatic()
    begin
        Page.Run(Page::"NRE L");
    end;

    [PageHandler]
    procedure HCrerr(var P: TestPage "NRE C")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
        Error('handler');
    end;

    [TryFunction]
    local procedure TryCrstatic()
    begin
        Page.Run(Page::"NRE C");
    end;

    [PageHandler]
    procedure HHrplat(var P: TestPage "NRE H")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
    end;

    [TryFunction]
    local procedure TryHrstatic()
    begin
        Page.Run(Page::"NRE H");
    end;

    [PageHandler]
    procedure HHrtest(var P: TestPage "NRE H")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [PageHandler]
    procedure HDocrplat(var P: TestPage "NRE Doc")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
    end;

    [TryFunction]
    local procedure TryDocrstatic()
    begin
        Page.Run(Page::"NRE Doc");
    end;

    [PageHandler]
    procedure HDocrtest(var P: TestPage "NRE Doc")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [PageHandler]
    procedure HWsrplat(var P: TestPage "NRE Ws")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
    end;

    [TryFunction]
    local procedure TryWsrstatic()
    begin
        Page.Run(Page::"NRE Ws");
    end;

    [PageHandler]
    procedure HWsrtest(var P: TestPage "NRE Ws")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [PageHandler]
    procedure HLprplat(var P: TestPage "NRE Lp")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
    end;

    [TryFunction]
    local procedure TryLprstatic()
    begin
        Page.Run(Page::"NRE Lp");
    end;

    [PageHandler]
    procedure HLprtest(var P: TestPage "NRE Lp")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [TryFunction]
    local procedure TryEmstatic()
    begin
        Page.RunModal(Page::"NRE E");
    end;

    [TryFunction]
    local procedure TryErstatic()
    begin
        Page.Run(Page::"NRE E");
    end;

    [TryFunction]
    local procedure TryLmvar(var P: Page "NRE L")
    begin
        P.RunModal();
    end;

    [TryFunction]
    local procedure TryCmvar(var P: Page "NRE C")
    begin
        P.RunModal();
    end;

    [TryFunction]
    local procedure TryHmvar(var P: Page "NRE H")
    begin
        P.RunModal();
    end;

    [TryFunction]
    local procedure TryDocmvar(var P: Page "NRE Doc")
    begin
        P.RunModal();
    end;

    [TryFunction]
    local procedure TryWsmvar(var P: Page "NRE Ws")
    begin
        P.RunModal();
    end;

    [TryFunction]
    local procedure TryLpmvar(var P: Page "NRE Lp")
    begin
        P.RunModal();
    end;

    [TryFunction]
    local procedure TryLrvar(var P: Page "NRE L")
    begin
        P.Run();
    end;

    [TryFunction]
    local procedure TryCrvar(var P: Page "NRE C")
    begin
        P.Run();
    end;

    [TryFunction]
    local procedure TryHrvar(var P: Page "NRE H")
    begin
        P.Run();
    end;

    [TryFunction]
    local procedure TryDocrvar(var P: Page "NRE Doc")
    begin
        P.Run();
    end;

    [TryFunction]
    local procedure TryWsrvar(var P: Page "NRE Ws")
    begin
        P.Run();
    end;

    [TryFunction]
    local procedure TryLprvar(var P: Page "NRE Lp")
    begin
        P.Run();
    end;

    [TryFunction]
    local procedure TryEmvar(var P: Page "NRE E")
    begin
        P.RunModal();
    end;

    [TryFunction]
    local procedure TryErvar(var P: Page "NRE E")
    begin
        P.Run();
    end;

    [PageHandler]
    procedure HCrplat(var P: TestPage "NRE C")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
    end;

    [PageHandler]
    procedure HCrtest(var P: TestPage "NRE C")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [TryFunction]
    local procedure TryActC(var O: TestPage "NRE Opener")
    begin
        O.OpenC.Invoke();
    end;

    [TryFunction]
    local procedure TryCloseC(var T: TestPage "NRE C")
    begin
        T.Close();
    end;

    [PageHandler]
    procedure HLrplat(var P: TestPage "NRE L")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
    end;

    [PageHandler]
    procedure HLrtest(var P: TestPage "NRE L")
    var
        Pub: Codeunit "NRE Pub";
    begin
        Pub.Raise('in');
        P.Close();
        Pub.Raise('closed');
    end;

    [TryFunction]
    local procedure TryActL(var O: TestPage "NRE Opener")
    begin
        O.OpenL.Invoke();
    end;

    [TryFunction]
    local procedure TryCloseL(var T: TestPage "NRE L")
    begin
        T.Close();
    end;
}
