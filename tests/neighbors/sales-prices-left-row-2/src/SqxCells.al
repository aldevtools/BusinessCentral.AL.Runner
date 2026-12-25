// A record handed to Page.Run or Page.RunModal: its filter on a Boolean field reads as a number whatever method wrote
// it (SetRange, CopyFilter, SetView, Copy, SetRecFilter, a RecordRef's SetView, Copy and SetRecFilter, SetSelectionFilter)
// and whatever OnInit did to Rec (nothing, Reset, the identical SetRange, SetView, CopyFilter), before and after a
// TestPage SetFilter on another field. Area: handed filter writer x OnInit write x route (trapped Run, RunModal).
// local object: the page writes to Rec in OnInit and the tests commit.
table 50990 "NB SQX Row"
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
        key(PK; Flag, "No.") { Clustered = true; }
    }
}

table 50991 "NB SQX Cfg"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Code[10]) { }
        field(2; Form; Code[20]) { }
    }

    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

codeunit 50991 "NB SQX Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Value: Text)
    begin
        Entries += Value + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;
}

page 50990 "NB SQX List"
{
    PageType = List;
    SourceTable = "NB SQX Row";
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
        Cfg: Record "NB SQX Cfg";
        Src: Record "NB SQX Row";
    begin
        if not Cfg.Get('') then
            exit;
        case Cfg.Form of
            'RESET':
                Rec.Reset();
            'SAME':
                Rec.SetRange(Flag, true);
            'VIEW':
                Rec.SetView('WHERE(Flag=CONST(false))');
            'CFIL':
                begin
                    Src.SetRange(Flag, false);
                    Src.CopyFilter(Flag, Rec.Flag);
                end;
        end;
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQX Log";
    begin
        Log.Add(StrSubstNo('open g%1 flag=%2', Rec.FilterGroup(), Rec.GetFilter(Flag)));
    end;
}

codeunit 50992 "NB SQX Handed Writer Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQX Log";

    local procedure Go(Route: Text; Writer: Code[20]; Init: Code[20])
    var
        Cfg: Record "NB SQX Cfg";
        Row: Record "NB SQX Row";
        Src: Record "NB SQX Row";
        P: TestPage "NB SQX List";
        Pg: Page "NB SQX List";
        RR: RecordRef;
        RR2: RecordRef;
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
        Row.Reset();
        case Writer of
            'RANGE':
                Row.SetRange(Flag, true);
            'CFILTER':
                begin
                    Src.SetRange(Flag, true);
                    Src.CopyFilter(Flag, Row.Flag);
                end;
            'SETVIEW':
                Row.SetView('WHERE(Flag=CONST(true))');
            'COPY':
                begin
                    Src.SetRange(Flag, true);
                    Row.Copy(Src);
                end;
            'RECFILTER':
                begin
                    Row.Get(true, 1);
                    Row.SetRecFilter();
                end;
            'RRVIEW':
                begin
                    RR.Open(Database::"NB SQX Row");
                    RR.SetView('WHERE(Flag=CONST(true))');
                    RR.SetTable(Row);
                end;
            'RRCOPY':
                begin
                    Src.SetRange(Flag, true);
                    RR2.GetTable(Src);
                    RR.Open(Database::"NB SQX Row");
                    RR.Copy(RR2);
                    RR.SetTable(Row);
                end;
            'RRRECF':
                begin
                    Row.Get(true, 1);
                    RR.GetTable(Row);
                    RR.SetRecFilter();
                    RR.SetTable(Row);
                end;
            'SELECT':
                begin
                    Row.Get(true, 1);
                    Pg.SetSelectionFilter(Row);
                end;
        end;
        if Route = 'TRAP' then begin
            P.Trap();
            Page.Run(Page::"NB SQX List", Row);
            Read(P);
            P.Close();
        end else
            Page.RunModal(Page::"NB SQX List", Row);
        Np.Observe('at', Log.Take());
        if Writer = 'SELECT' then
            Np.Expect('at', 'open g0 flag=No;gf=0;set1 gf=0 tag=A..D;set2 gf=0 tag=B..D;')
        else
            Np.Expect('at', 'open g0 flag=Yes;gf=1;set1 gf=1 tag=A..D;set2 gf=1 tag=B..D;');
        Np.Verify();
    end;

    local procedure Read(var P: TestPage "NB SQX List")
    begin
        Log.Add(StrSubstNo('gf=%1', P.Filter.GetFilter(Flag)));
        P.Filter.SetFilter(Tag, 'A..D');
        Log.Add(StrSubstNo('set1 gf=%1 tag=%2', P.Filter.GetFilter(Flag), P.Filter.GetFilter(Tag)));
        P.Filter.SetFilter(Tag, 'B..D');
        Log.Add(StrSubstNo('set2 gf=%1 tag=%2', P.Filter.GetFilter(Flag), P.Filter.GetFilter(Tag)));
    end;

    [ModalPageHandler]
    procedure ListModal(var P: TestPage "NB SQX List")
    begin
        Read(P);
    end;

    [Test]
    procedure SQX_trap_range_none()
    begin
        Go('TRAP', 'RANGE', 'NONE');
    end;

    [Test]
    procedure SQX_trap_range_reset()
    begin
        Go('TRAP', 'RANGE', 'RESET');
    end;

    [Test]
    procedure SQX_trap_range_same()
    begin
        Go('TRAP', 'RANGE', 'SAME');
    end;

    [Test]
    procedure SQX_trap_range_view()
    begin
        Go('TRAP', 'RANGE', 'VIEW');
    end;

    [Test]
    procedure SQX_trap_range_cfil()
    begin
        Go('TRAP', 'RANGE', 'CFIL');
    end;

    [Test]
    procedure SQX_trap_cfilter_none()
    begin
        Go('TRAP', 'CFILTER', 'NONE');
    end;

    [Test]
    procedure SQX_trap_cfilter_reset()
    begin
        Go('TRAP', 'CFILTER', 'RESET');
    end;

    [Test]
    procedure SQX_trap_cfilter_same()
    begin
        Go('TRAP', 'CFILTER', 'SAME');
    end;

    [Test]
    procedure SQX_trap_cfilter_view()
    begin
        Go('TRAP', 'CFILTER', 'VIEW');
    end;

    [Test]
    procedure SQX_trap_cfilter_cfil()
    begin
        Go('TRAP', 'CFILTER', 'CFIL');
    end;

    [Test]
    procedure SQX_trap_setview_none()
    begin
        Go('TRAP', 'SETVIEW', 'NONE');
    end;

    [Test]
    procedure SQX_trap_setview_reset()
    begin
        Go('TRAP', 'SETVIEW', 'RESET');
    end;

    [Test]
    procedure SQX_trap_setview_same()
    begin
        Go('TRAP', 'SETVIEW', 'SAME');
    end;

    [Test]
    procedure SQX_trap_setview_view()
    begin
        Go('TRAP', 'SETVIEW', 'VIEW');
    end;

    [Test]
    procedure SQX_trap_setview_cfil()
    begin
        Go('TRAP', 'SETVIEW', 'CFIL');
    end;

    [Test]
    procedure SQX_trap_copy_none()
    begin
        Go('TRAP', 'COPY', 'NONE');
    end;

    [Test]
    procedure SQX_trap_copy_reset()
    begin
        Go('TRAP', 'COPY', 'RESET');
    end;

    [Test]
    procedure SQX_trap_copy_same()
    begin
        Go('TRAP', 'COPY', 'SAME');
    end;

    [Test]
    procedure SQX_trap_copy_view()
    begin
        Go('TRAP', 'COPY', 'VIEW');
    end;

    [Test]
    procedure SQX_trap_copy_cfil()
    begin
        Go('TRAP', 'COPY', 'CFIL');
    end;

    [Test]
    procedure SQX_trap_recfilter_none()
    begin
        Go('TRAP', 'RECFILTER', 'NONE');
    end;

    [Test]
    procedure SQX_trap_recfilter_reset()
    begin
        Go('TRAP', 'RECFILTER', 'RESET');
    end;

    [Test]
    procedure SQX_trap_recfilter_same()
    begin
        Go('TRAP', 'RECFILTER', 'SAME');
    end;

    [Test]
    procedure SQX_trap_recfilter_view()
    begin
        Go('TRAP', 'RECFILTER', 'VIEW');
    end;

    [Test]
    procedure SQX_trap_recfilter_cfil()
    begin
        Go('TRAP', 'RECFILTER', 'CFIL');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_range_none()
    begin
        Go('MODAL', 'RANGE', 'NONE');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_range_reset()
    begin
        Go('MODAL', 'RANGE', 'RESET');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_range_same()
    begin
        Go('MODAL', 'RANGE', 'SAME');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_range_view()
    begin
        Go('MODAL', 'RANGE', 'VIEW');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_range_cfil()
    begin
        Go('MODAL', 'RANGE', 'CFIL');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_cfilter_none()
    begin
        Go('MODAL', 'CFILTER', 'NONE');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_cfilter_reset()
    begin
        Go('MODAL', 'CFILTER', 'RESET');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_cfilter_same()
    begin
        Go('MODAL', 'CFILTER', 'SAME');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_cfilter_view()
    begin
        Go('MODAL', 'CFILTER', 'VIEW');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_cfilter_cfil()
    begin
        Go('MODAL', 'CFILTER', 'CFIL');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_setview_none()
    begin
        Go('MODAL', 'SETVIEW', 'NONE');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_setview_reset()
    begin
        Go('MODAL', 'SETVIEW', 'RESET');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_setview_same()
    begin
        Go('MODAL', 'SETVIEW', 'SAME');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_setview_view()
    begin
        Go('MODAL', 'SETVIEW', 'VIEW');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_setview_cfil()
    begin
        Go('MODAL', 'SETVIEW', 'CFIL');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_copy_none()
    begin
        Go('MODAL', 'COPY', 'NONE');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_copy_reset()
    begin
        Go('MODAL', 'COPY', 'RESET');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_copy_same()
    begin
        Go('MODAL', 'COPY', 'SAME');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_copy_view()
    begin
        Go('MODAL', 'COPY', 'VIEW');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_copy_cfil()
    begin
        Go('MODAL', 'COPY', 'CFIL');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_recfilter_none()
    begin
        Go('MODAL', 'RECFILTER', 'NONE');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_recfilter_reset()
    begin
        Go('MODAL', 'RECFILTER', 'RESET');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_recfilter_same()
    begin
        Go('MODAL', 'RECFILTER', 'SAME');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_recfilter_view()
    begin
        Go('MODAL', 'RECFILTER', 'VIEW');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_recfilter_cfil()
    begin
        Go('MODAL', 'RECFILTER', 'CFIL');
    end;

    [Test]
    procedure SQX_trap_rrview_none()
    begin
        Go('TRAP', 'RRVIEW', 'NONE');
    end;

    [Test]
    procedure SQX_trap_rrview_same()
    begin
        Go('TRAP', 'RRVIEW', 'SAME');
    end;

    [Test]
    procedure SQX_trap_rrcopy_none()
    begin
        Go('TRAP', 'RRCOPY', 'NONE');
    end;

    [Test]
    procedure SQX_trap_rrcopy_same()
    begin
        Go('TRAP', 'RRCOPY', 'SAME');
    end;

    [Test]
    procedure SQX_trap_rrrecf_none()
    begin
        Go('TRAP', 'RRRECF', 'NONE');
    end;

    [Test]
    procedure SQX_trap_rrrecf_same()
    begin
        Go('TRAP', 'RRRECF', 'SAME');
    end;

    [Test]
    procedure SQX_trap_select_none()
    begin
        Go('TRAP', 'SELECT', 'NONE');
    end;

    [Test]
    procedure SQX_trap_select_same()
    begin
        Go('TRAP', 'SELECT', 'SAME');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_rrview_none()
    begin
        Go('MODAL', 'RRVIEW', 'NONE');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_rrview_same()
    begin
        Go('MODAL', 'RRVIEW', 'SAME');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_rrcopy_none()
    begin
        Go('MODAL', 'RRCOPY', 'NONE');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_rrcopy_same()
    begin
        Go('MODAL', 'RRCOPY', 'SAME');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_rrrecf_none()
    begin
        Go('MODAL', 'RRRECF', 'NONE');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_rrrecf_same()
    begin
        Go('MODAL', 'RRRECF', 'SAME');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_select_none()
    begin
        Go('MODAL', 'SELECT', 'NONE');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure SQX_modal_select_same()
    begin
        Go('MODAL', 'SELECT', 'SAME');
    end;
}
