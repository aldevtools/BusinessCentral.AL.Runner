// Reports of state_tests.al, after H8InitStateFixtures.al of corpus PR 3119. OnInitReport logs the globals it sees, then
// does what the log's mode says: 0 returns, 1 Error, 2 CurrReport.Quit after it wrote a row, 3 CurrReport.Quit.
codeunit 50132 "HST Log"
{
    SingleInstance = true;

    var
        Txt: Text;
        CurrentMode: Integer;

    procedure SetMode(V: Integer)
    begin
        CurrentMode := V;
    end;

    procedure Mode(): Integer
    begin
        exit(CurrentMode);
    end;

    procedure Add(V: Text)
    begin
        Txt += V;
    end;

    procedure Take(): Text
    var
        R: Text;
    begin
        R := Txt;
        Txt := '';
        exit(R);
    end;

    procedure Init()
    var
        Row: Record "HST Row";
    begin
        case CurrentMode of
            1:
                Error('init boom');
            2:
                begin
                    Row."Code" := 'I';
                    Row.Insert();
                end;
        end;
    end;

    procedure Quits(): Boolean
    begin
        exit(CurrentMode in [2, 3]);
    end;

    procedure WriteRow()
    var
        Row: Record "HST Row";
    begin
        Row."Code" := 'F';
        Row.Insert();
    end;
}

table 50101 "HST Row"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
    }
    keys
    {
        key(PK; "Code") { }
    }
}

report 50120 "HST Rdlc"
{
    UseRequestPage = false;
    DefaultRenderingLayout = R;

    dataset
    {
        dataitem(Numbers; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }

            trigger OnPreDataItem()
            begin
                Log.Add('d');
            end;
        }
    }

    rendering
    {
        layout(R) { Type = RDLC; LayoutFile = './src/rdlc.rdl'; }
    }

    trigger OnInitReport()
    begin
        Log.Add('i(' + Own + ',' + P + ')');
        Own += 'o';
        Log.Init();
        if Log.Quits() then
            CurrReport.Quit();
    end;

    var
        Log: Codeunit "HST Log";
        P: Text;
        Own: Text;

    procedure F(): Text
    begin
        Log.WriteRow();
        P += 'p';
        exit(Own + ',' + P);
    end;
}

report 50121 "HST RdlcPage"
{
    DefaultRenderingLayout = R;

    dataset
    {
        dataitem(Numbers; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }

            trigger OnPreDataItem()
            begin
                Log.Add('d');
            end;
        }
    }

    rendering
    {
        layout(R) { Type = RDLC; LayoutFile = './src/rdlc.rdl'; }
    }

    trigger OnInitReport()
    begin
        Log.Add('i(' + Own + ',' + P + ')');
        Own += 'o';
        Log.Init();
        if Log.Quits() then
            CurrReport.Quit();
    end;

    var
        Log: Codeunit "HST Log";
        P: Text;
        Own: Text;

    procedure F(): Text
    begin
        Log.WriteRow();
        P += 'p';
        exit(Own + ',' + P);
    end;
}

report 50122 "HST Page"
{
    dataset
    {
        dataitem(Numbers; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }

            trigger OnPreDataItem()
            begin
                Log.Add('d');
            end;
        }
    }

    trigger OnInitReport()
    begin
        Log.Add('i(' + Own + ',' + P + ')');
        Own += 'o';
        Log.Init();
        if Log.Quits() then
            CurrReport.Quit();
    end;

    var
        Log: Codeunit "HST Log";
        P: Text;
        Own: Text;

    procedure F(): Text
    begin
        Log.WriteRow();
        P += 'p';
        exit(Own + ',' + P);
    end;
}
