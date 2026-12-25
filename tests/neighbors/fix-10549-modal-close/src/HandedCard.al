// The cells of the corpus probe PageRunHandedCard.al (BC 28.5 answers). A cell that differs from BC fails with its log.

table 65900 "NRF HC Card Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 65901 "NRF HC Card TRow"
{
    TableType = Temporary;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 65902 "NRF HC Card Log"
{
    SingleInstance = true;
    var
        T: Text;
    procedure Start() begin T := ''; end;
    procedure Add(S: Text) begin T += S + ';'; end;
    procedure Get(): Text begin exit(T); end;
}
page 65903 "NRF HC Card ST"
{
    PageType = Card;
    SourceTable = "NRF HC Card Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    var
        Log: Codeunit "NRF HC Card Log";
        i: Integer;
    begin
        Log.Add(StrSubstNo('open %1/%2', Rec.Id, Rec.Count()));
        if Rec.IsEmpty() then
            for i := 1 to 3 do begin
                Rec.Id := i;
                Rec.Insert();
            end;
        Log.Add(StrSubstNo('left %1', Rec.Id));
    end;
}
codeunit 65906 "NRF HC Handed ST Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Log: Codeunit "NRF HC Card Log";
    local procedure Seed()
    var
        Row: Record "NRF HC Card Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to 3 do begin
            Row.Id := i;
            Row.Insert();
        end;
        Log.Start();
    end;
    [Test]
    [HandlerFunctions('MST,RST')]
    procedure ST_g0_m()
    var
        P: Page "NRF HC Card ST";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 0/0;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MST,RST')]
    procedure ST_g0_r()
    var
        P: Page "NRF HC Card ST";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 0/0;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MST,RST')]
    procedure ST_g0_mm()
    var
        P: Page "NRF HC Card ST";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        P.RunModal();
        Log.Add('-');
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 0/0;left 3;shows 3;-;open 3/3;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MST,RST')]
    procedure ST_g0_mr()
    var
        P: Page "NRF HC Card ST";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        P.RunModal();
        Log.Add('-');
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 0/0;left 3;shows 3;-;open 3/3;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MST,RST')]
    procedure ST_g0_rr()
    var
        P: Page "NRF HC Card ST";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        P.Run();
        Log.Add('-');
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 0/0;left 3;shows 3;-;open 0/0;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MST,RST')]
    procedure ST_g1_m()
    var
        P: Page "NRF HC Card ST";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 1;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 1/0;left 3;shows 1;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MST,RST')]
    procedure ST_g1_r()
    var
        P: Page "NRF HC Card ST";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 1;
        P.SetRecord(Row);
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 1/0;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MST,RST')]
    procedure ST_g1_mm()
    var
        P: Page "NRF HC Card ST";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 1;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 1/0;left 3;shows 1;-;open 1/3;left 1;shows 1;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MST,RST')]
    procedure ST_g1_mr()
    var
        P: Page "NRF HC Card ST";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 1;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 1/0;left 3;shows 1;-;open 1/3;left 1;shows 1;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MST,RST')]
    procedure ST_g1_rr()
    var
        P: Page "NRF HC Card ST";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 1;
        P.SetRecord(Row);
        P.Run();
        Log.Add('-');
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 1/0;left 3;shows 3;-;open 0/0;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MST,RST')]
    procedure ST_g2_m()
    var
        P: Page "NRF HC Card ST";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 2;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 2/0;left 3;shows 2;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MST,RST')]
    procedure ST_g2_r()
    var
        P: Page "NRF HC Card ST";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 2;
        P.SetRecord(Row);
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 2/0;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MST,RST')]
    procedure ST_g2_mm()
    var
        P: Page "NRF HC Card ST";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 2;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 2/0;left 3;shows 2;-;open 2/3;left 2;shows 2;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MST,RST')]
    procedure ST_g9_m()
    var
        P: Page "NRF HC Card ST";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 9;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 9/0;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MST,RST')]
    procedure ST_g9_r()
    var
        P: Page "NRF HC Card ST";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 9;
        P.SetRecord(Row);
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 9/0;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MST,RST')]
    procedure ST_g9_mm()
    var
        P: Page "NRF HC Card ST";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 9;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 9/0;left 3;shows 3;-;open 3/3;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MST,RST')]
    procedure ST_static1_m()
    var
        P: Page "NRF HC Card ST";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 1;
        Page.RunModal(Page::"NRF HC Card ST", Row);
        Log.Add('-');
        if Log.Get() <> 'open 1/3;left 1;shows 1;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MST,RST')]
    procedure ST_static1_r()
    var
        P: Page "NRF HC Card ST";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 1;
        Page.Run(Page::"NRF HC Card ST", Row);
        Log.Add('-');
        if Log.Get() <> 'open 1/3;left 1;shows 1;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MST,RST')]
    procedure ST_static2_m()
    var
        P: Page "NRF HC Card ST";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 2;
        Page.RunModal(Page::"NRF HC Card ST", Row);
        Log.Add('-');
        if Log.Get() <> 'open 2/3;left 2;shows 2;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MST,RST')]
    procedure ST_static2_r()
    var
        P: Page "NRF HC Card ST";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 2;
        Page.Run(Page::"NRF HC Card ST", Row);
        Log.Add('-');
        if Log.Get() <> 'open 2/3;left 2;shows 2;-;' then
            Error('OBS %1', Log.Get());
    end;
    [ModalPageHandler]
    procedure MST(var P: TestPage "NRF HC Card ST")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;
    [PageHandler]
    procedure RST(var P: TestPage "NRF HC Card ST")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;
}
page 65904 "NRF HC Card TT"
{
    PageType = Card;
    SourceTable = "NRF HC Card TRow";
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    var
        Log: Codeunit "NRF HC Card Log";
        i: Integer;
    begin
        Log.Add(StrSubstNo('open %1/%2', Rec.Id, Rec.Count()));
        if Rec.IsEmpty() then
            for i := 1 to 3 do begin
                Rec.Id := i;
                Rec.Insert();
            end;
        Log.Add(StrSubstNo('left %1', Rec.Id));
    end;
}
codeunit 65907 "NRF HC Handed TT Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Log: Codeunit "NRF HC Card Log";
    local procedure Seed()
    var
        Row: Record "NRF HC Card Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to 3 do begin
            Row.Id := i;
            Row.Insert();
        end;
        Log.Start();
    end;
    [Test]
    [HandlerFunctions('MTT,RTT')]
    procedure TT_g0_m()
    var
        P: Page "NRF HC Card TT";
        Row: Record "NRF HC Card TRow";
    begin
        Seed();
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 0/0;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MTT,RTT')]
    procedure TT_g0_r()
    var
        P: Page "NRF HC Card TT";
        Row: Record "NRF HC Card TRow";
    begin
        Seed();
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 0/0;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MTT,RTT')]
    procedure TT_g0_mm()
    var
        P: Page "NRF HC Card TT";
        Row: Record "NRF HC Card TRow";
    begin
        Seed();
        P.RunModal();
        Log.Add('-');
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 0/0;left 3;shows 3;-;open 3/3;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MTT,RTT')]
    procedure TT_g0_mr()
    var
        P: Page "NRF HC Card TT";
        Row: Record "NRF HC Card TRow";
    begin
        Seed();
        P.RunModal();
        Log.Add('-');
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 0/0;left 3;shows 3;-;open 3/3;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MTT,RTT')]
    procedure TT_g0_rr()
    var
        P: Page "NRF HC Card TT";
        Row: Record "NRF HC Card TRow";
    begin
        Seed();
        P.Run();
        Log.Add('-');
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 0/0;left 3;shows 3;-;open 0/0;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MTT,RTT')]
    procedure TT_g1_m()
    var
        P: Page "NRF HC Card TT";
        Row: Record "NRF HC Card TRow";
    begin
        Seed();
        Row.Id := 1;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 1/0;left 3;shows 1;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MTT,RTT')]
    procedure TT_g1_r()
    var
        P: Page "NRF HC Card TT";
        Row: Record "NRF HC Card TRow";
    begin
        Seed();
        Row.Id := 1;
        P.SetRecord(Row);
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 1/0;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MTT,RTT')]
    procedure TT_g1_mm()
    var
        P: Page "NRF HC Card TT";
        Row: Record "NRF HC Card TRow";
    begin
        Seed();
        Row.Id := 1;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 1/0;left 3;shows 1;-;open 1/3;left 1;shows 1;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MTT,RTT')]
    procedure TT_g1_mr()
    var
        P: Page "NRF HC Card TT";
        Row: Record "NRF HC Card TRow";
    begin
        Seed();
        Row.Id := 1;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 1/0;left 3;shows 1;-;open 1/3;left 1;shows 1;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MTT,RTT')]
    procedure TT_g1_rr()
    var
        P: Page "NRF HC Card TT";
        Row: Record "NRF HC Card TRow";
    begin
        Seed();
        Row.Id := 1;
        P.SetRecord(Row);
        P.Run();
        Log.Add('-');
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 1/0;left 3;shows 3;-;open 0/0;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MTT,RTT')]
    procedure TT_g2_m()
    var
        P: Page "NRF HC Card TT";
        Row: Record "NRF HC Card TRow";
    begin
        Seed();
        Row.Id := 2;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 2/0;left 3;shows 2;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MTT,RTT')]
    procedure TT_g2_r()
    var
        P: Page "NRF HC Card TT";
        Row: Record "NRF HC Card TRow";
    begin
        Seed();
        Row.Id := 2;
        P.SetRecord(Row);
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 2/0;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MTT,RTT')]
    procedure TT_g2_mm()
    var
        P: Page "NRF HC Card TT";
        Row: Record "NRF HC Card TRow";
    begin
        Seed();
        Row.Id := 2;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 2/0;left 3;shows 2;-;open 2/3;left 2;shows 2;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MTT,RTT')]
    procedure TT_g9_m()
    var
        P: Page "NRF HC Card TT";
        Row: Record "NRF HC Card TRow";
    begin
        Seed();
        Row.Id := 9;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 9/0;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MTT,RTT')]
    procedure TT_g9_r()
    var
        P: Page "NRF HC Card TT";
        Row: Record "NRF HC Card TRow";
    begin
        Seed();
        Row.Id := 9;
        P.SetRecord(Row);
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 9/0;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MTT,RTT')]
    procedure TT_g9_mm()
    var
        P: Page "NRF HC Card TT";
        Row: Record "NRF HC Card TRow";
    begin
        Seed();
        Row.Id := 9;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 9/0;left 3;shows 3;-;open 3/3;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MTT,RTT')]
    procedure TT_static1_m()
    var
        P: Page "NRF HC Card TT";
        Row: Record "NRF HC Card TRow";
    begin
        Seed();
        Row.Id := 1;
        Page.RunModal(Page::"NRF HC Card TT", Row);
        Log.Add('-');
        if Log.Get() <> 'open 1/0;left 3;shows 1;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MTT,RTT')]
    procedure TT_static1_r()
    var
        P: Page "NRF HC Card TT";
        Row: Record "NRF HC Card TRow";
    begin
        Seed();
        Row.Id := 1;
        Page.Run(Page::"NRF HC Card TT", Row);
        Log.Add('-');
        if Log.Get() <> 'open 1/0;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MTT,RTT')]
    procedure TT_static2_m()
    var
        P: Page "NRF HC Card TT";
        Row: Record "NRF HC Card TRow";
    begin
        Seed();
        Row.Id := 2;
        Page.RunModal(Page::"NRF HC Card TT", Row);
        Log.Add('-');
        if Log.Get() <> 'open 2/0;left 3;shows 2;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MTT,RTT')]
    procedure TT_static2_r()
    var
        P: Page "NRF HC Card TT";
        Row: Record "NRF HC Card TRow";
    begin
        Seed();
        Row.Id := 2;
        Page.Run(Page::"NRF HC Card TT", Row);
        Log.Add('-');
        if Log.Get() <> 'open 2/0;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [ModalPageHandler]
    procedure MTT(var P: TestPage "NRF HC Card TT")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;
    [PageHandler]
    procedure RTT(var P: TestPage "NRF HC Card TT")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;
}
page 65905 "NRF HC Card S"
{
    PageType = Card;
    SourceTable = "NRF HC Card Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    var
        Log: Codeunit "NRF HC Card Log";
        i: Integer;
    begin
        Log.Add(StrSubstNo('open %1/%2', Rec.Id, Rec.Count()));
        if Rec.FindLast() then;
        Log.Add(StrSubstNo('left %1', Rec.Id));
    end;
}
codeunit 65908 "NRF HC Handed S Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Log: Codeunit "NRF HC Card Log";
    local procedure Seed()
    var
        Row: Record "NRF HC Card Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to 3 do begin
            Row.Id := i;
            Row.Insert();
        end;
        Log.Start();
    end;
    [Test]
    [HandlerFunctions('MS,RS')]
    procedure S_g0_m()
    var
        P: Page "NRF HC Card S";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 0/3;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MS,RS')]
    procedure S_g0_r()
    var
        P: Page "NRF HC Card S";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 0/3;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MS,RS')]
    procedure S_g0_mm()
    var
        P: Page "NRF HC Card S";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        P.RunModal();
        Log.Add('-');
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 0/3;left 3;shows 3;-;open 3/3;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MS,RS')]
    procedure S_g0_mr()
    var
        P: Page "NRF HC Card S";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        P.RunModal();
        Log.Add('-');
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 0/3;left 3;shows 3;-;open 3/3;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MS,RS')]
    procedure S_g0_rr()
    var
        P: Page "NRF HC Card S";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        P.Run();
        Log.Add('-');
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 0/3;left 3;shows 3;-;open 0/3;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MS,RS')]
    procedure S_g1_m()
    var
        P: Page "NRF HC Card S";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 1;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 1/3;left 3;shows 1;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MS,RS')]
    procedure S_g1_r()
    var
        P: Page "NRF HC Card S";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 1;
        P.SetRecord(Row);
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 1/3;left 3;shows 1;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MS,RS')]
    procedure S_g1_mm()
    var
        P: Page "NRF HC Card S";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 1;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 1/3;left 3;shows 1;-;open 1/3;left 3;shows 1;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MS,RS')]
    procedure S_g1_mr()
    var
        P: Page "NRF HC Card S";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 1;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 1/3;left 3;shows 1;-;open 1/3;left 3;shows 1;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MS,RS')]
    procedure S_g1_rr()
    var
        P: Page "NRF HC Card S";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 1;
        P.SetRecord(Row);
        P.Run();
        Log.Add('-');
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 1/3;left 3;shows 1;-;open 0/3;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MS,RS')]
    procedure S_g2_m()
    var
        P: Page "NRF HC Card S";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 2;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 2/3;left 3;shows 2;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MS,RS')]
    procedure S_g2_r()
    var
        P: Page "NRF HC Card S";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 2;
        P.SetRecord(Row);
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 2/3;left 3;shows 2;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MS,RS')]
    procedure S_g2_mm()
    var
        P: Page "NRF HC Card S";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 2;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 2/3;left 3;shows 2;-;open 2/3;left 3;shows 2;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MS,RS')]
    procedure S_g9_m()
    var
        P: Page "NRF HC Card S";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 9;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 9/3;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MS,RS')]
    procedure S_g9_r()
    var
        P: Page "NRF HC Card S";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 9;
        P.SetRecord(Row);
        P.Run();
        Log.Add('-');
        if Log.Get() <> 'open 9/3;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MS,RS')]
    procedure S_g9_mm()
    var
        P: Page "NRF HC Card S";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 9;
        P.SetRecord(Row);
        P.RunModal();
        Log.Add('-');
        P.RunModal();
        Log.Add('-');
        if Log.Get() <> 'open 9/3;left 3;shows 3;-;open 3/3;left 3;shows 3;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MS,RS')]
    procedure S_static1_m()
    var
        P: Page "NRF HC Card S";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 1;
        Page.RunModal(Page::"NRF HC Card S", Row);
        Log.Add('-');
        if Log.Get() <> 'open 1/3;left 3;shows 1;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MS,RS')]
    procedure S_static1_r()
    var
        P: Page "NRF HC Card S";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 1;
        Page.Run(Page::"NRF HC Card S", Row);
        Log.Add('-');
        if Log.Get() <> 'open 1/3;left 3;shows 1;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MS,RS')]
    procedure S_static2_m()
    var
        P: Page "NRF HC Card S";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 2;
        Page.RunModal(Page::"NRF HC Card S", Row);
        Log.Add('-');
        if Log.Get() <> 'open 2/3;left 3;shows 2;-;' then
            Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('MS,RS')]
    procedure S_static2_r()
    var
        P: Page "NRF HC Card S";
        Row: Record "NRF HC Card Row";
    begin
        Seed();
        Row.Id := 2;
        Page.Run(Page::"NRF HC Card S", Row);
        Log.Add('-');
        if Log.Get() <> 'open 2/3;left 3;shows 2;-;' then
            Error('OBS %1', Log.Get());
    end;
    [ModalPageHandler]
    procedure MS(var P: TestPage "NRF HC Card S")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;
    [PageHandler]
    procedure RS(var P: TestPage "NRF HC Card S")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;
}
