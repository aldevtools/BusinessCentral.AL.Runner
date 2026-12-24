page 50104 "MG Plain"
{
    PageType = Card;
    SourceTable = "MG Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Cfg.Note('open[' + Rec.GetFilter("No.") + ']' + Rec."No.");
        if Cfg.Closes('EO') then
            Error('boomO');
    end;

    var
        Cfg: Codeunit "MG Cfg";
        G: Integer;

    procedure SetG(N: Integer)
    begin
        G := N;
    end;

    procedure GetG(): Integer
    begin
        exit(G);
    end;
}

codeunit 50106 "MG Scope Tests"
{
    Subtype = Test;

    var
        Cfg: Codeunit "MG Cfg";
        Out: Text;

    [Test]
    [HandlerFunctions('H3')]
    procedure Plain_Globals()
    var
        Assert: Codeunit Assert;
        P: Page "MG Plain";
    begin
        Seed();
        P.SetG(5);
        Cfg.Globals('', '', '', true);
        P.RunModal();
        Done('ok', Format(P.GetG()));
        Cfg.Globals('', '', '', false);
        asserterror P.RunModal();
        Done('handlererr', Format(P.GetG()) + ' E=' + GetLastErrorText());
        P.SetG(7);
        Cfg.Globals('', '', 'EO', false);
        asserterror P.RunModal();
        Done('openerr', Format(P.GetG()) + ' E=' + GetLastErrorText() + ' ' + Cfg.Trace());
        P.SetG(8);
        asserterror Error('unrelated');
        Done('unrelated', Format(P.GetG()));
        Assert.AreEqual('ok~5^handlererr~0 E=HERR^openerr~0 E=boomO open[]^unrelated~8^', Out, 'rows that differ');
    end;

    [Test]
    [HandlerFunctions('H3')]
    procedure Plain_Settings()
    var
        Assert: Codeunit Assert;
        P: Page "MG Plain";
        R: Record "MG Row";
    begin
        Seed();
        P.LookupMode(true);
        P.Editable(false);
        R.SetFilter("No.", '2|3');
        P.SetTableView(R);
        R.Get('3');
        P.SetRecord(R);
        Cfg.Globals('', '', '', false);
        asserterror P.RunModal();
        Done('first', Cfg.Trace());
        Cfg.Globals('', '', '', true);
        Done('after', 'lookup=' + Format(P.LookupMode()) + ' editable=' + Format(P.Editable()));
        P.RunModal();
        Done('again', Cfg.Trace());
        P.GetRecord(R);
        Done('getrecord', R."No.");
        Assert.AreEqual('first~open[2|3]3^after~lookup=No editable=Yes^again~open[]^getrecord~1^', Out, 'rows that differ');
    end;

    [Test]
    [HandlerFunctions('H3')]
    procedure Plain_SettingsKept()
    var
        Assert: Codeunit Assert;
        P: Page "MG Plain";
        R: Record "MG Row";
    begin
        Seed();
        P.LookupMode(true);
        P.Editable(false);
        R.SetFilter("No.", '2|3');
        P.SetTableView(R);
        R.Get('3');
        P.SetRecord(R);
        Cfg.Globals('', '', '', true);
        P.RunModal();
        Done('kfirst', Cfg.Trace());
        Cfg.Globals('', '', '', true);
        Done('kafter', 'lookup=' + Format(P.LookupMode()) + ' editable=' + Format(P.Editable()));
        P.RunModal();
        Done('kagain', Cfg.Trace());
        // kagain: BC keeps the SetTableView filter here (open[2|3]3); main and this change drop it.
        Assert.AreEqual('kfirst~open[2|3]3^kafter~lookup=Yes editable=No^kagain~open[]3^', Out, 'rows that differ');
    end;

    [ModalPageHandler]
    procedure H3(var T: TestPage "MG Plain")
    begin
        if Cfg.Ok() then
            T.OK().Invoke()
        else
            Error('HERR');
    end;

    local procedure Seed()
    var
        R: Record "MG Row";
    begin
        Out := '';
        R.DeleteAll();
        R."No." := '1';
        R.Insert();
        R."No." := '2';
        R.Insert();
        R."No." := '3';
        R.Insert();
        Commit();
    end;

    local procedure Done(Name: Text; S: Text)
    begin
        Out += Name + '~' + S + '^';
    end;
}
