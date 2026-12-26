// A handed record's filters stand whatever OnInit wrote to them (BC 28.5, corpus PR 2568): OnInit sets the identical
// filter, sets and clears another field, makes a FilterGroup round trip, or resets a record handed without filters
// before OnOpenPage filters it. The form's leading O makes OnOpenPage set the Boolean filter itself.
table 50896 "NB SQW Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Tag; Code[10]) { }
        field(3; Flag; Boolean) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 50896 "NB SQW List"
{
    PageType = List;
    SourceTable = "NB SQW Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field(Tag; Rec.Tag) { }
                field(Flag; Rec.Flag) { }
            }
        }
    }

    trigger OnInit()
    var
        Cfg: Record "NB SQJ Cfg";
    begin
        if not Cfg.Get('') then
            exit;
        case Cfg.Form of
            'SAME', 'OSAME':
                Rec.SetRange(Flag, true);
            'OTHER', 'OOTHER':
                begin
                    Rec.SetRange(Tag, 'B');
                    Rec.SetRange(Tag);
                end;
            'GROUP', 'OGROUP':
                begin
                    Rec.FilterGroup(2);
                    Rec.FilterGroup(0);
                end;
            'ORESET':
                Rec.Reset();
        end;
    end;

    trigger OnOpenPage()
    var
        Cfg: Record "NB SQJ Cfg";
        Log: Codeunit "NB SQJ Log";
    begin
        if Cfg.Get('') then
            if CopyStr(Cfg.Form, 1, 1) = 'O' then
                if Cfg.Form <> 'OTHER' then
                    Rec.SetRange(Flag, true);
        Log.Add(StrSubstNo('g%1 flag=%2 tag=%3', Rec.FilterGroup(), Rec.GetFilter(Flag), Rec.GetFilter(Tag)));
    end;
}

codeunit 50896 "NB SQW Rewrite Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    local procedure Go(Route: Text; Handed: Boolean; Init: Code[20])
    var
        Cfg: Record "NB SQJ Cfg";
        Row: Record "NB SQW Row";
        P: TestPage "NB SQW List";
        I: Integer;
    begin
        Np.Discard();
        Row.DeleteAll();
        for I := 1 to 4 do begin
            Row.Init();
            Row."No." := I;
            Row.Tag := CopyStr('DCBA', I, 1);
            Row.Flag := I in [1, 3];
            Row.Insert();
        end;
        Cfg.DeleteAll();
        Cfg.Form := Init;
        Cfg.Insert();
        Commit();
        Log.Take();
        if Handed then
            Row.SetRange(Flag, true);
        case Route of
            'TRAP':
                begin
                    P.Trap();
                    Page.Run(Page::"NB SQW List", Row);
                    Read(P);
                    P.Close();
                end;
            'HANDLER':
                Page.Run(Page::"NB SQW List", Row);
            'MODAL':
                Page.RunModal(Page::"NB SQW List", Row);
        end;
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'g0 flag=Yes tag=;gf=1 first=1;');
        Np.Verify();
    end;

    local procedure Read(var P: TestPage "NB SQW List")
    var
        First: Text;
    begin
        if P.First() then
            First := P."No.".Value();
        Log.Add(StrSubstNo('gf=%1 first=%2', P.Filter.GetFilter(Flag), First));
    end;

    [PageHandler]
    procedure ListPage(var P: TestPage "NB SQW List")
    begin
        Read(P);
    end;

    [ModalPageHandler]
    procedure ListModal(var P: TestPage "NB SQW List")
    begin
        Read(P);
    end;

    [Test]
    procedure SQW_trap_f_none()
    begin
        Go('TRAP', true, 'NONE');
    end;

    [Test]
    procedure SQW_trap_f_same()
    begin
        Go('TRAP', true, 'SAME');
    end;

    [Test]
    procedure SQW_trap_f_other()
    begin
        Go('TRAP', true, 'OTHER');
    end;

    [Test]
    procedure SQW_trap_f_group()
    begin
        Go('TRAP', true, 'GROUP');
    end;

    [Test]
    procedure SQW_trap_n_onone()
    begin
        Go('TRAP', false, 'ONONE');
    end;

    [Test]
    procedure SQW_trap_n_osame()
    begin
        Go('TRAP', false, 'OSAME');
    end;

    [Test]
    procedure SQW_trap_n_oother()
    begin
        Go('TRAP', false, 'OOTHER');
    end;

    [Test]
    procedure SQW_trap_n_ogroup()
    begin
        Go('TRAP', false, 'OGROUP');
    end;

    [Test]
    procedure SQW_trap_n_oreset()
    begin
        Go('TRAP', false, 'ORESET');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQW_modal_f_none()
    begin
        Go('MODAL', true, 'NONE');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQW_modal_f_same()
    begin
        Go('MODAL', true, 'SAME');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQW_modal_f_other()
    begin
        Go('MODAL', true, 'OTHER');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQW_modal_f_group()
    begin
        Go('MODAL', true, 'GROUP');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQW_modal_n_onone()
    begin
        Go('MODAL', false, 'ONONE');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQW_modal_n_osame()
    begin
        Go('MODAL', false, 'OSAME');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQW_modal_n_oother()
    begin
        Go('MODAL', false, 'OOTHER');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQW_modal_n_ogroup()
    begin
        Go('MODAL', false, 'OGROUP');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQW_modal_n_oreset()
    begin
        Go('MODAL', false, 'ORESET');
    end;

    [Test]
    [HandlerFunctions('ListPage')]
    procedure SQW_handler_f_none()
    begin
        Go('HANDLER', true, 'NONE');
    end;

    [Test]
    [HandlerFunctions('ListPage')]
    procedure SQW_handler_f_same()
    begin
        Go('HANDLER', true, 'SAME');
    end;

    [Test]
    [HandlerFunctions('ListPage')]
    procedure SQW_handler_f_other()
    begin
        Go('HANDLER', true, 'OTHER');
    end;

    [Test]
    [HandlerFunctions('ListPage')]
    procedure SQW_handler_f_group()
    begin
        Go('HANDLER', true, 'GROUP');
    end;

    [Test]
    [HandlerFunctions('ListPage')]
    procedure SQW_handler_n_onone()
    begin
        Go('HANDLER', false, 'ONONE');
    end;

    [Test]
    [HandlerFunctions('ListPage')]
    procedure SQW_handler_n_osame()
    begin
        Go('HANDLER', false, 'OSAME');
    end;

    [Test]
    [HandlerFunctions('ListPage')]
    procedure SQW_handler_n_oother()
    begin
        Go('HANDLER', false, 'OOTHER');
    end;

    [Test]
    [HandlerFunctions('ListPage')]
    procedure SQW_handler_n_ogroup()
    begin
        Go('HANDLER', false, 'OGROUP');
    end;

    [Test]
    [HandlerFunctions('ListPage')]
    procedure SQW_handler_n_oreset()
    begin
        Go('HANDLER', false, 'ORESET');
    end;
}
