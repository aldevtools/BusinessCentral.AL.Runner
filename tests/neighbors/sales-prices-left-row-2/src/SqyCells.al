// A record handed to Page.Run or Page.RunModal with a filter on an Integer field: what the TestPage reads of it before and
// after two SetFilter steps on another field. Area: field (alone, next to a Boolean filter) x writer (Record, RecordRef)
// x value (one, a..b, a|b) x route (trapped Run, PageHandler Run, RunModal) x filter group (0; 2, 3, 4). Generated.
table 50992 "NB SQY Row"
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

codeunit 50996 "NB SQY Log"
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

page 50991 "NB SQY List"
{
    PageType = List;
    SourceTable = "NB SQY Row";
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

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQY Log";
    begin
        Log.Add(StrSubstNo('open g%1 no=%2 flag=%3', Rec.FilterGroup(), Rec.GetFilter("No."), Rec.GetFilter(Flag)));
    end;
}

codeunit 50993 "NB SQY Trap Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQY Log";

    local procedure Seed()
    var
        Row: Record "NB SQY Row";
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
        Commit();
        Log.Take();
    end;

    local procedure Read(var P: TestPage "NB SQY List")
    begin
        Log.Add(StrSubstNo('no=%1', P.Filter.GetFilter("No.")));
        P.Filter.SetFilter(Flag, 'Yes');
        P.Filter.SetFilter(Flag, 'No');
        Log.Add(StrSubstNo('set flag=%1 no=%2', P.Filter.GetFilter(Flag), P.Filter.GetFilter("No.")));
    end;

    [Test]
    procedure SQY_trap_range1_one_alone()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.SetRange("No.", 2);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_range1_one_bool()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.SetRange("No.", 2);
        Row.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_range2_rng_alone()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.SetRange("No.", 1, 3);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_range2_rng_bool()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.SetRange("No.", 1, 3);
        Row.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_setfilter_one_alone()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.SetFilter("No.", '2');
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_setfilter_one_bool()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.SetFilter("No.", '2');
        Row.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_setfilter_rng_alone()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.SetFilter("No.", '1..3');
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_setfilter_rng_bool()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.SetFilter("No.", '1..3');
        Row.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_setfilter_or_alone()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.SetFilter("No.", '1|3');
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_setfilter_or_bool()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.SetFilter("No.", '1|3');
        Row.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_setfilter_many_alone()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.SetFilter("No.", '1|2|4');
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|2|4 flag=;no=1|2|4;set flag=0 no=1|2|4;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_setfilter_many_bool()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.SetFilter("No.", '1|2|4');
        Row.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|2|4 flag=Yes;no=1|2|4;set flag=0 no=1|2|4;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_cfilter_one_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Src.CopyFilter("No.", Row."No.");
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_cfilter_one_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Src.CopyFilter("No.", Row."No.");
        Row.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_cfilter_rng_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Src.CopyFilter("No.", Row."No.");
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_cfilter_rng_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Src.CopyFilter("No.", Row."No.");
        Row.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_cfilter_or_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Src.CopyFilter("No.", Row."No.");
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_cfilter_or_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Src.CopyFilter("No.", Row."No.");
        Row.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_cfilters_one_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Row.CopyFilters(Src);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_cfilters_one_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Src.SetRange(Flag, true);
        Row.CopyFilters(Src);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_cfilters_rng_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Row.CopyFilters(Src);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_cfilters_rng_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Src.SetRange(Flag, true);
        Row.CopyFilters(Src);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_cfilters_or_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Row.CopyFilters(Src);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_cfilters_or_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Src.SetRange(Flag, true);
        Row.CopyFilters(Src);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_setview_one_alone()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(2))');
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_setview_one_bool()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(2),Flag=CONST(true))');
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_setview_rng_alone()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(1..3))');
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_setview_rng_bool()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(1..3),Flag=CONST(true))');
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_setview_or_alone()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(1|3))');
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_setview_or_bool()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(1|3),Flag=CONST(true))');
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_setview_many_alone()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(1|2|4))');
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|2|4 flag=;no=1|2|4;set flag=0 no=1|2|4;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_setview_many_bool()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(1|2|4),Flag=CONST(true))');
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|2|4 flag=Yes;no=1|2|4;set flag=0 no=1|2|4;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_copy_one_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Row.Copy(Src);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_copy_one_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Src.SetRange(Flag, true);
        Row.Copy(Src);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_copy_rng_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Row.Copy(Src);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_copy_rng_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Src.SetRange(Flag, true);
        Row.Copy(Src);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_copy_or_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Row.Copy(Src);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_copy_or_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Src.SetRange(Flag, true);
        Row.Copy(Src);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_recfilter_one_alone()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.Get(2);
        Row.SetRecFilter();
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_recfilter_one_bool()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.Get(2);
        Row.SetRecFilter();
        Row.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrrange1_one_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetRange(2);
        RR.SetTable(Row);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrrange1_one_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetRange(2);
        RR.SetTable(Row);
        Row.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrrange2_rng_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetRange(1, 3);
        RR.SetTable(Row);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrrange2_rng_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetRange(1, 3);
        RR.SetTable(Row);
        Row.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrsetfilter_one_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetFilter('2');
        RR.SetTable(Row);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrsetfilter_one_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetFilter('2');
        RR.SetTable(Row);
        Row.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrsetfilter_rng_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetFilter('1..3');
        RR.SetTable(Row);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrsetfilter_rng_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetFilter('1..3');
        RR.SetTable(Row);
        Row.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrsetfilter_or_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetFilter('1|3');
        RR.SetTable(Row);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrsetfilter_or_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetFilter('1|3');
        RR.SetTable(Row);
        Row.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrview_one_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.SetView('WHERE(No.=FILTER(2))');
        RR.SetTable(Row);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrview_one_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.SetView('WHERE(No.=FILTER(2),Flag=CONST(true))');
        RR.SetTable(Row);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrview_rng_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.SetView('WHERE(No.=FILTER(1..3))');
        RR.SetTable(Row);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrview_rng_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.SetView('WHERE(No.=FILTER(1..3),Flag=CONST(true))');
        RR.SetTable(Row);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrview_or_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.SetView('WHERE(No.=FILTER(1|3))');
        RR.SetTable(Row);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrview_or_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.SetView('WHERE(No.=FILTER(1|3),Flag=CONST(true))');
        RR.SetTable(Row);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrcopy_one_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        RR: RecordRef;
        RR2: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '2');
        RR2.GetTable(Src);
        RR.Open(Database::"NB SQY Row");
        RR.Copy(RR2);
        RR.SetTable(Row);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrcopy_one_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        RR: RecordRef;
        RR2: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Src.SetRange(Flag, true);
        RR2.GetTable(Src);
        RR.Open(Database::"NB SQY Row");
        RR.Copy(RR2);
        RR.SetTable(Row);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrcopy_rng_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        RR: RecordRef;
        RR2: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        RR2.GetTable(Src);
        RR.Open(Database::"NB SQY Row");
        RR.Copy(RR2);
        RR.SetTable(Row);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrcopy_rng_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        RR: RecordRef;
        RR2: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Src.SetRange(Flag, true);
        RR2.GetTable(Src);
        RR.Open(Database::"NB SQY Row");
        RR.Copy(RR2);
        RR.SetTable(Row);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrcopy_or_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        RR: RecordRef;
        RR2: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        RR2.GetTable(Src);
        RR.Open(Database::"NB SQY Row");
        RR.Copy(RR2);
        RR.SetTable(Row);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrcopy_or_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        RR: RecordRef;
        RR2: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Src.SetRange(Flag, true);
        RR2.GetTable(Src);
        RR.Open(Database::"NB SQY Row");
        RR.Copy(RR2);
        RR.SetTable(Row);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrrecf_one_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.Get(2);
        RR.GetTable(Row);
        RR.SetRecFilter();
        RR.SetTable(Row);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_rrrecf_one_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.Get(2);
        RR.GetTable(Row);
        RR.SetRecFilter();
        RR.SetTable(Row);
        Row.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_select_one_alone()
    var
        Row: Record "NB SQY Row";
        Pg: Page "NB SQY List";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.Get(2);
        Pg.SetSelectionFilter(Row);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=0 flag=;no=0;set flag=0 no=0;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_select_one_bool()
    var
        Row: Record "NB SQY Row";
        Pg: Page "NB SQY List";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.Get(2);
        Pg.SetSelectionFilter(Row);
        Row.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=0 flag=Yes;no=0;set flag=0 no=0;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_setview2_rng_alone()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.FilterGroup(2);
        Row.SetView('WHERE(No.=FILTER(1..3))');
        Row.FilterGroup(0);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no= flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_setview2_rng_bool()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.FilterGroup(2);
        Row.SetView('WHERE(No.=FILTER(1..3),Flag=CONST(true))');
        Row.FilterGroup(0);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no= flag=;no=1..3;set flag=1 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_setfilter3_rng_alone()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.FilterGroup(3);
        Row.SetFilter("No.", '1..3');
        Row.FilterGroup(0);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no= flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_setfilter3_rng_bool()
    var
        Row: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.FilterGroup(3);
        Row.SetFilter("No.", '1..3');
        Row.SetRange(Flag, true);
        Row.FilterGroup(0);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no= flag=;no=1..3;set flag=1 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_cfilter4_rng_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.FilterGroup(4);
        Src.SetFilter("No.", '1..3');
        Src.CopyFilter("No.", Row."No.");
        Row.FilterGroup(0);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no= flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    procedure SQY_trap_cfilter4_rng_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        P: TestPage "NB SQY List";
    begin
        Seed();
        Row.FilterGroup(4);
        Src.SetFilter("No.", '1..3');
        Src.CopyFilter("No.", Row."No.");
        Row.SetRange(Flag, true);
        Row.FilterGroup(0);
        P.Trap();
        Page.Run(Page::"NB SQY List", Row);
        Read(P);
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no= flag=;no=1..3;set flag=1 no=1..3;');
        Np.Verify();
    end;
}

codeunit 50994 "NB SQY Page Handler Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQY Log";

    local procedure Seed()
    var
        Row: Record "NB SQY Row";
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
        Commit();
        Log.Take();
    end;

    local procedure Read(var P: TestPage "NB SQY List")
    begin
        Log.Add(StrSubstNo('no=%1', P.Filter.GetFilter("No.")));
        P.Filter.SetFilter(Flag, 'Yes');
        P.Filter.SetFilter(Flag, 'No');
        Log.Add(StrSubstNo('set flag=%1 no=%2', P.Filter.GetFilter(Flag), P.Filter.GetFilter("No.")));
    end;

    [PageHandler]
    procedure ListHandler(var P: TestPage "NB SQY List")
    begin
        Read(P);
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_range1_one_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetRange("No.", 2);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_range1_one_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetRange("No.", 2);
        Row.SetRange(Flag, true);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_range2_rng_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetRange("No.", 1, 3);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_range2_rng_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetRange("No.", 1, 3);
        Row.SetRange(Flag, true);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_setfilter_one_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetFilter("No.", '2');
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_setfilter_one_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetFilter("No.", '2');
        Row.SetRange(Flag, true);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_setfilter_rng_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetFilter("No.", '1..3');
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_setfilter_rng_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetFilter("No.", '1..3');
        Row.SetRange(Flag, true);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_setfilter_or_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetFilter("No.", '1|3');
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_setfilter_or_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetFilter("No.", '1|3');
        Row.SetRange(Flag, true);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_setfilter_many_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetFilter("No.", '1|2|4');
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|2|4 flag=;no=1|2|4;set flag=0 no=1|2|4;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_setfilter_many_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetFilter("No.", '1|2|4');
        Row.SetRange(Flag, true);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|2|4 flag=Yes;no=1|2|4;set flag=0 no=1|2|4;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_cfilter_one_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Src.CopyFilter("No.", Row."No.");
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_cfilter_one_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Src.CopyFilter("No.", Row."No.");
        Row.SetRange(Flag, true);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_cfilter_rng_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Src.CopyFilter("No.", Row."No.");
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_cfilter_rng_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Src.CopyFilter("No.", Row."No.");
        Row.SetRange(Flag, true);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_cfilter_or_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Src.CopyFilter("No.", Row."No.");
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_cfilter_or_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Src.CopyFilter("No.", Row."No.");
        Row.SetRange(Flag, true);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_cfilters_one_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Row.CopyFilters(Src);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_cfilters_one_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Src.SetRange(Flag, true);
        Row.CopyFilters(Src);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_cfilters_rng_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Row.CopyFilters(Src);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_cfilters_rng_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Src.SetRange(Flag, true);
        Row.CopyFilters(Src);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_cfilters_or_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Row.CopyFilters(Src);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_cfilters_or_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Src.SetRange(Flag, true);
        Row.CopyFilters(Src);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_setview_one_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(2))');
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_setview_one_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(2),Flag=CONST(true))');
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_setview_rng_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(1..3))');
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_setview_rng_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(1..3),Flag=CONST(true))');
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_setview_or_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(1|3))');
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_setview_or_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(1|3),Flag=CONST(true))');
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_setview_many_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(1|2|4))');
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|2|4 flag=;no=1|2|4;set flag=0 no=1|2|4;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_setview_many_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(1|2|4),Flag=CONST(true))');
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|2|4 flag=Yes;no=1|2|4;set flag=0 no=1|2|4;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_copy_one_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Row.Copy(Src);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_copy_one_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Src.SetRange(Flag, true);
        Row.Copy(Src);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_copy_rng_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Row.Copy(Src);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_copy_rng_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Src.SetRange(Flag, true);
        Row.Copy(Src);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_copy_or_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Row.Copy(Src);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_copy_or_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Src.SetRange(Flag, true);
        Row.Copy(Src);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_recfilter_one_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.Get(2);
        Row.SetRecFilter();
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_recfilter_one_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.Get(2);
        Row.SetRecFilter();
        Row.SetRange(Flag, true);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrrange1_one_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetRange(2);
        RR.SetTable(Row);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrrange1_one_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetRange(2);
        RR.SetTable(Row);
        Row.SetRange(Flag, true);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrrange2_rng_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetRange(1, 3);
        RR.SetTable(Row);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrrange2_rng_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetRange(1, 3);
        RR.SetTable(Row);
        Row.SetRange(Flag, true);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrsetfilter_one_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetFilter('2');
        RR.SetTable(Row);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrsetfilter_one_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetFilter('2');
        RR.SetTable(Row);
        Row.SetRange(Flag, true);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrsetfilter_rng_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetFilter('1..3');
        RR.SetTable(Row);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrsetfilter_rng_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetFilter('1..3');
        RR.SetTable(Row);
        Row.SetRange(Flag, true);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrsetfilter_or_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetFilter('1|3');
        RR.SetTable(Row);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrsetfilter_or_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetFilter('1|3');
        RR.SetTable(Row);
        Row.SetRange(Flag, true);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrview_one_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.SetView('WHERE(No.=FILTER(2))');
        RR.SetTable(Row);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrview_one_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.SetView('WHERE(No.=FILTER(2),Flag=CONST(true))');
        RR.SetTable(Row);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrview_rng_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.SetView('WHERE(No.=FILTER(1..3))');
        RR.SetTable(Row);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrview_rng_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.SetView('WHERE(No.=FILTER(1..3),Flag=CONST(true))');
        RR.SetTable(Row);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrview_or_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.SetView('WHERE(No.=FILTER(1|3))');
        RR.SetTable(Row);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrview_or_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.SetView('WHERE(No.=FILTER(1|3),Flag=CONST(true))');
        RR.SetTable(Row);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrcopy_one_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        RR: RecordRef;
        RR2: RecordRef;
    begin
        Seed();
        Src.SetFilter("No.", '2');
        RR2.GetTable(Src);
        RR.Open(Database::"NB SQY Row");
        RR.Copy(RR2);
        RR.SetTable(Row);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrcopy_one_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        RR: RecordRef;
        RR2: RecordRef;
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Src.SetRange(Flag, true);
        RR2.GetTable(Src);
        RR.Open(Database::"NB SQY Row");
        RR.Copy(RR2);
        RR.SetTable(Row);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrcopy_rng_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        RR: RecordRef;
        RR2: RecordRef;
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        RR2.GetTable(Src);
        RR.Open(Database::"NB SQY Row");
        RR.Copy(RR2);
        RR.SetTable(Row);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrcopy_rng_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        RR: RecordRef;
        RR2: RecordRef;
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Src.SetRange(Flag, true);
        RR2.GetTable(Src);
        RR.Open(Database::"NB SQY Row");
        RR.Copy(RR2);
        RR.SetTable(Row);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrcopy_or_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        RR: RecordRef;
        RR2: RecordRef;
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        RR2.GetTable(Src);
        RR.Open(Database::"NB SQY Row");
        RR.Copy(RR2);
        RR.SetTable(Row);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrcopy_or_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        RR: RecordRef;
        RR2: RecordRef;
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Src.SetRange(Flag, true);
        RR2.GetTable(Src);
        RR.Open(Database::"NB SQY Row");
        RR.Copy(RR2);
        RR.SetTable(Row);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrrecf_one_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        Row.Get(2);
        RR.GetTable(Row);
        RR.SetRecFilter();
        RR.SetTable(Row);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_rrrecf_one_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        Row.Get(2);
        RR.GetTable(Row);
        RR.SetRecFilter();
        RR.SetTable(Row);
        Row.SetRange(Flag, true);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_select_one_alone()
    var
        Row: Record "NB SQY Row";
        Pg: Page "NB SQY List";
    begin
        Seed();
        Row.Get(2);
        Pg.SetSelectionFilter(Row);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=0 flag=;no=0;set flag=0 no=0;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_select_one_bool()
    var
        Row: Record "NB SQY Row";
        Pg: Page "NB SQY List";
    begin
        Seed();
        Row.Get(2);
        Pg.SetSelectionFilter(Row);
        Row.SetRange(Flag, true);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=0 flag=Yes;no=0;set flag=0 no=0;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_setview2_rng_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.FilterGroup(2);
        Row.SetView('WHERE(No.=FILTER(1..3))');
        Row.FilterGroup(0);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no= flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_setview2_rng_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.FilterGroup(2);
        Row.SetView('WHERE(No.=FILTER(1..3),Flag=CONST(true))');
        Row.FilterGroup(0);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no= flag=;no=1..3;set flag=1 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_setfilter3_rng_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.FilterGroup(3);
        Row.SetFilter("No.", '1..3');
        Row.FilterGroup(0);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no= flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_setfilter3_rng_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.FilterGroup(3);
        Row.SetFilter("No.", '1..3');
        Row.SetRange(Flag, true);
        Row.FilterGroup(0);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no= flag=;no=1..3;set flag=1 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_cfilter4_rng_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Row.FilterGroup(4);
        Src.SetFilter("No.", '1..3');
        Src.CopyFilter("No.", Row."No.");
        Row.FilterGroup(0);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no= flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_ph_cfilter4_rng_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Row.FilterGroup(4);
        Src.SetFilter("No.", '1..3');
        Src.CopyFilter("No.", Row."No.");
        Row.SetRange(Flag, true);
        Row.FilterGroup(0);
        Page.Run(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no= flag=;no=1..3;set flag=1 no=1..3;');
        Np.Verify();
    end;
}

codeunit 50995 "NB SQY Modal Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQY Log";

    local procedure Seed()
    var
        Row: Record "NB SQY Row";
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
        Commit();
        Log.Take();
    end;

    local procedure Read(var P: TestPage "NB SQY List")
    begin
        Log.Add(StrSubstNo('no=%1', P.Filter.GetFilter("No.")));
        P.Filter.SetFilter(Flag, 'Yes');
        P.Filter.SetFilter(Flag, 'No');
        Log.Add(StrSubstNo('set flag=%1 no=%2', P.Filter.GetFilter(Flag), P.Filter.GetFilter("No.")));
    end;

    [ModalPageHandler]
    procedure ListHandler(var P: TestPage "NB SQY List")
    begin
        Read(P);
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_range1_one_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetRange("No.", 2);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_range1_one_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetRange("No.", 2);
        Row.SetRange(Flag, true);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_range2_rng_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetRange("No.", 1, 3);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_range2_rng_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetRange("No.", 1, 3);
        Row.SetRange(Flag, true);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_setfilter_one_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetFilter("No.", '2');
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_setfilter_one_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetFilter("No.", '2');
        Row.SetRange(Flag, true);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_setfilter_rng_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetFilter("No.", '1..3');
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_setfilter_rng_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetFilter("No.", '1..3');
        Row.SetRange(Flag, true);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_setfilter_or_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetFilter("No.", '1|3');
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_setfilter_or_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetFilter("No.", '1|3');
        Row.SetRange(Flag, true);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_setfilter_many_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetFilter("No.", '1|2|4');
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|2|4 flag=;no=1|2|4;set flag=0 no=1|2|4;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_setfilter_many_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetFilter("No.", '1|2|4');
        Row.SetRange(Flag, true);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|2|4 flag=Yes;no=1|2|4;set flag=0 no=1|2|4;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_cfilter_one_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Src.CopyFilter("No.", Row."No.");
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_cfilter_one_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Src.CopyFilter("No.", Row."No.");
        Row.SetRange(Flag, true);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_cfilter_rng_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Src.CopyFilter("No.", Row."No.");
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_cfilter_rng_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Src.CopyFilter("No.", Row."No.");
        Row.SetRange(Flag, true);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_cfilter_or_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Src.CopyFilter("No.", Row."No.");
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_cfilter_or_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Src.CopyFilter("No.", Row."No.");
        Row.SetRange(Flag, true);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_cfilters_one_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Row.CopyFilters(Src);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_cfilters_one_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Src.SetRange(Flag, true);
        Row.CopyFilters(Src);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_cfilters_rng_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Row.CopyFilters(Src);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_cfilters_rng_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Src.SetRange(Flag, true);
        Row.CopyFilters(Src);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_cfilters_or_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Row.CopyFilters(Src);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_cfilters_or_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Src.SetRange(Flag, true);
        Row.CopyFilters(Src);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_setview_one_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(2))');
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_setview_one_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(2),Flag=CONST(true))');
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_setview_rng_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(1..3))');
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_setview_rng_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(1..3),Flag=CONST(true))');
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_setview_or_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(1|3))');
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_setview_or_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(1|3),Flag=CONST(true))');
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_setview_many_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(1|2|4))');
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|2|4 flag=;no=1|2|4;set flag=0 no=1|2|4;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_setview_many_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.SetView('WHERE(No.=FILTER(1|2|4),Flag=CONST(true))');
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|2|4 flag=Yes;no=1|2|4;set flag=0 no=1|2|4;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_copy_one_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Row.Copy(Src);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_copy_one_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Src.SetRange(Flag, true);
        Row.Copy(Src);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_copy_rng_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Row.Copy(Src);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_copy_rng_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Src.SetRange(Flag, true);
        Row.Copy(Src);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_copy_or_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Row.Copy(Src);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_copy_or_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Src.SetRange(Flag, true);
        Row.Copy(Src);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_recfilter_one_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.Get(2);
        Row.SetRecFilter();
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_recfilter_one_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.Get(2);
        Row.SetRecFilter();
        Row.SetRange(Flag, true);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrrange1_one_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetRange(2);
        RR.SetTable(Row);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrrange1_one_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetRange(2);
        RR.SetTable(Row);
        Row.SetRange(Flag, true);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrrange2_rng_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetRange(1, 3);
        RR.SetTable(Row);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrrange2_rng_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetRange(1, 3);
        RR.SetTable(Row);
        Row.SetRange(Flag, true);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrsetfilter_one_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetFilter('2');
        RR.SetTable(Row);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrsetfilter_one_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetFilter('2');
        RR.SetTable(Row);
        Row.SetRange(Flag, true);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrsetfilter_rng_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetFilter('1..3');
        RR.SetTable(Row);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrsetfilter_rng_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetFilter('1..3');
        RR.SetTable(Row);
        Row.SetRange(Flag, true);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrsetfilter_or_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetFilter('1|3');
        RR.SetTable(Row);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrsetfilter_or_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.Field(1).SetFilter('1|3');
        RR.SetTable(Row);
        Row.SetRange(Flag, true);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrview_one_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.SetView('WHERE(No.=FILTER(2))');
        RR.SetTable(Row);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrview_one_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.SetView('WHERE(No.=FILTER(2),Flag=CONST(true))');
        RR.SetTable(Row);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrview_rng_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.SetView('WHERE(No.=FILTER(1..3))');
        RR.SetTable(Row);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrview_rng_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.SetView('WHERE(No.=FILTER(1..3),Flag=CONST(true))');
        RR.SetTable(Row);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrview_or_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.SetView('WHERE(No.=FILTER(1|3))');
        RR.SetTable(Row);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrview_or_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB SQY Row");
        RR.SetView('WHERE(No.=FILTER(1|3),Flag=CONST(true))');
        RR.SetTable(Row);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrcopy_one_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        RR: RecordRef;
        RR2: RecordRef;
    begin
        Seed();
        Src.SetFilter("No.", '2');
        RR2.GetTable(Src);
        RR.Open(Database::"NB SQY Row");
        RR.Copy(RR2);
        RR.SetTable(Row);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrcopy_one_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        RR: RecordRef;
        RR2: RecordRef;
    begin
        Seed();
        Src.SetFilter("No.", '2');
        Src.SetRange(Flag, true);
        RR2.GetTable(Src);
        RR.Open(Database::"NB SQY Row");
        RR.Copy(RR2);
        RR.SetTable(Row);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrcopy_rng_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        RR: RecordRef;
        RR2: RecordRef;
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        RR2.GetTable(Src);
        RR.Open(Database::"NB SQY Row");
        RR.Copy(RR2);
        RR.SetTable(Row);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrcopy_rng_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        RR: RecordRef;
        RR2: RecordRef;
    begin
        Seed();
        Src.SetFilter("No.", '1..3');
        Src.SetRange(Flag, true);
        RR2.GetTable(Src);
        RR.Open(Database::"NB SQY Row");
        RR.Copy(RR2);
        RR.SetTable(Row);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1..3 flag=Yes;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrcopy_or_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        RR: RecordRef;
        RR2: RecordRef;
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        RR2.GetTable(Src);
        RR.Open(Database::"NB SQY Row");
        RR.Copy(RR2);
        RR.SetTable(Row);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrcopy_or_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
        RR: RecordRef;
        RR2: RecordRef;
    begin
        Seed();
        Src.SetFilter("No.", '1|3');
        Src.SetRange(Flag, true);
        RR2.GetTable(Src);
        RR.Open(Database::"NB SQY Row");
        RR.Copy(RR2);
        RR.SetTable(Row);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=1|3 flag=Yes;no=1|3;set flag=0 no=1|3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrrecf_one_alone()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        Row.Get(2);
        RR.GetTable(Row);
        RR.SetRecFilter();
        RR.SetTable(Row);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_rrrecf_one_bool()
    var
        Row: Record "NB SQY Row";
        RR: RecordRef;
    begin
        Seed();
        Row.Get(2);
        RR.GetTable(Row);
        RR.SetRecFilter();
        RR.SetTable(Row);
        Row.SetRange(Flag, true);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=2 flag=Yes;no=2;set flag=0 no=2;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_select_one_alone()
    var
        Row: Record "NB SQY Row";
        Pg: Page "NB SQY List";
    begin
        Seed();
        Row.Get(2);
        Pg.SetSelectionFilter(Row);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=0 flag=;no=0;set flag=0 no=0;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_select_one_bool()
    var
        Row: Record "NB SQY Row";
        Pg: Page "NB SQY List";
    begin
        Seed();
        Row.Get(2);
        Pg.SetSelectionFilter(Row);
        Row.SetRange(Flag, true);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no=0 flag=Yes;no=0;set flag=0 no=0;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_setview2_rng_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.FilterGroup(2);
        Row.SetView('WHERE(No.=FILTER(1..3))');
        Row.FilterGroup(0);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no= flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_setview2_rng_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.FilterGroup(2);
        Row.SetView('WHERE(No.=FILTER(1..3),Flag=CONST(true))');
        Row.FilterGroup(0);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no= flag=;no=1..3;set flag=1 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_setfilter3_rng_alone()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.FilterGroup(3);
        Row.SetFilter("No.", '1..3');
        Row.FilterGroup(0);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no= flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_setfilter3_rng_bool()
    var
        Row: Record "NB SQY Row";
    begin
        Seed();
        Row.FilterGroup(3);
        Row.SetFilter("No.", '1..3');
        Row.SetRange(Flag, true);
        Row.FilterGroup(0);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no= flag=;no=1..3;set flag=1 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_cfilter4_rng_alone()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Row.FilterGroup(4);
        Src.SetFilter("No.", '1..3');
        Src.CopyFilter("No.", Row."No.");
        Row.FilterGroup(0);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no= flag=;no=1..3;set flag=0 no=1..3;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQY_modal_cfilter4_rng_bool()
    var
        Row: Record "NB SQY Row";
        Src: Record "NB SQY Row";
    begin
        Seed();
        Row.FilterGroup(4);
        Src.SetFilter("No.", '1..3');
        Src.CopyFilter("No.", Row."No.");
        Row.SetRange(Flag, true);
        Row.FilterGroup(0);
        Page.RunModal(Page::"NB SQY List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'open g0 no= flag=;no=1..3;set flag=1 no=1..3;');
        Np.Verify();
    end;
}
