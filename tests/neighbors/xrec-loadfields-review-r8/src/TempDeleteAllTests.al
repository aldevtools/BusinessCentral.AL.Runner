// BC's answer is the last argument of each cell (28 series, minor 5). Name: the filter selects 1, 2 or all 3 rows; where
// the Clear is (BD, D, AD of the extension; PBD, PD, PAD a table procedure called on xRec there; TD the table's own; NONE).
codeunit 50103 "TD Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Go(Last: Code[10]; Site: Text; Bc: Text)
    var
        R: Record "TD Row" temporary;
        Mode: Codeunit "TD Mode";
        Out: Text;
        I: Integer;
    begin
        for I := 1 to 3 do begin
            R.K := 'K' + Format(I);
            R.Insert(false);
        end;
        R.SetRange(K, 'K1', Last);
        Mode.Arm(Site);
        R.DeleteAll(true);
        Out := Mode.All() + ' after=' + R.GetFilters() + '/' + R.K + '/n=' + Format(R.Count()) + '/left ';
        R.Reset();
        if R.FindSet() then
            repeat
                Out += R.K + ';';
            until R.Next() = 0;
        if Out <> Bc then
            Error('BC: %1 HERE: %2', Bc, Out);
    end;

    [Test]
    procedure ONE_NONE()
    begin
        Go('K1', 'NONE', '?');
    end;

    [Test]
    procedure ONE_BD()
    begin
        Go('K1', 'BD', '?');
    end;

    [Test]
    procedure ONE_D()
    begin
        Go('K1', 'D', '?');
    end;

    [Test]
    procedure ONE_AD()
    begin
        Go('K1', 'AD', '?');
    end;

    [Test]
    procedure ONE_PBD()
    begin
        Go('K1', 'PBD', '?');
    end;

    [Test]
    procedure ONE_PD()
    begin
        Go('K1', 'PD', '?');
    end;

    [Test]
    procedure ONE_PAD()
    begin
        Go('K1', 'PAD', '?');
    end;

    [Test]
    procedure ONE_TD()
    begin
        Go('K1', 'TD', '?');
    end;

    [Test]
    procedure TWO_NONE()
    begin
        Go('K2', 'NONE', '?');
    end;

    [Test]
    procedure TWO_BD()
    begin
        Go('K2', 'BD', '?');
    end;

    [Test]
    procedure TWO_D()
    begin
        Go('K2', 'D', '?');
    end;

    [Test]
    procedure TWO_AD()
    begin
        Go('K2', 'AD', '?');
    end;

    [Test]
    procedure TWO_PBD()
    begin
        Go('K2', 'PBD', '?');
    end;

    [Test]
    procedure TWO_PD()
    begin
        Go('K2', 'PD', '?');
    end;

    [Test]
    procedure TWO_PAD()
    begin
        Go('K2', 'PAD', '?');
    end;

    [Test]
    procedure TWO_TD()
    begin
        Go('K2', 'TD', '?');
    end;

    [Test]
    procedure ALL_NONE()
    begin
        Go('K3', 'NONE', '?');
    end;

    [Test]
    procedure ALL_BD()
    begin
        Go('K3', 'BD', '?');
    end;

    [Test]
    procedure ALL_D()
    begin
        Go('K3', 'D', '?');
    end;

    [Test]
    procedure ALL_AD()
    begin
        Go('K3', 'AD', '?');
    end;

    [Test]
    procedure ALL_PBD()
    begin
        Go('K3', 'PBD', '?');
    end;

    [Test]
    procedure ALL_PD()
    begin
        Go('K3', 'PD', '?');
    end;

    [Test]
    procedure ALL_PAD()
    begin
        Go('K3', 'PAD', '?');
    end;

    [Test]
    procedure ALL_TD()
    begin
        Go('K3', 'TD', '?');
    end;
}
