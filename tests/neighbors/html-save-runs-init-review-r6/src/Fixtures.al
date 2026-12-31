table 98950 "H8 Row"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Data; Blob) { }
    }
    keys
    {
        key(PK; "Code") { }
    }
}

codeunit 98951 "H8 State Log"
{
    SingleInstance = true;

    var
        Txt: Text;
        InitMode: Integer;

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

    // 0 returns, 1 raises, 2 quits, 3 writes a row and quits.
    procedure SetMode(M: Integer)
    begin
        InitMode := M;
    end;

    procedure Mode(): Integer
    begin
        exit(InitMode);
    end;
}

report 98960 "H8 K1"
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
        layout(R) { Type = RDLC; LayoutFile = './reports/H8HtmlSave.rdl'; }
    }

    trigger OnInitReport()
    var
        Row: Record "H8 Row";
    begin
        Log.Add('i' + Format(StrLen(Own)) + Format(StrLen(P)));
        Own += 'o';
        case Log.Mode() of
            1:
                Error('init boom');
            2:
                CurrReport.Quit();
            3:
                begin
                    Row."Code" := 'I';
                    Row.Insert();
                    CurrReport.Quit();
                end;
        end;
    end;

    var
        Log: Codeunit "H8 State Log";
        P: Text;
        Own: Text;

    procedure G(): Text
    begin
        exit(Own + ',' + P);
    end;

    procedure F(): Text
    var
        Row: Record "H8 Row";
    begin
        Row."Code" := 'F';
        Row.Insert();
        P += 'p';
        exit(Own + ',' + P);
    end;
}

report 98961 "H8 K2"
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
        layout(R) { Type = RDLC; LayoutFile = './reports/H8HtmlSave.rdl'; }
    }

    trigger OnInitReport()
    var
        Row: Record "H8 Row";
    begin
        Log.Add('i' + Format(StrLen(Own)) + Format(StrLen(P)));
        Own += 'o';
        case Log.Mode() of
            1:
                Error('init boom');
            2:
                CurrReport.Quit();
            3:
                begin
                    Row."Code" := 'I';
                    Row.Insert();
                    CurrReport.Quit();
                end;
        end;
    end;

    var
        Log: Codeunit "H8 State Log";
        P: Text;
        Own: Text;

    procedure G(): Text
    begin
        exit(Own + ',' + P);
    end;

    procedure F(): Text
    var
        Row: Record "H8 Row";
    begin
        Row."Code" := 'F';
        Row.Insert();
        P += 'p';
        exit(Own + ',' + P);
    end;
}

report 98962 "H8 K3"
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
    var
        Row: Record "H8 Row";
    begin
        Log.Add('i' + Format(StrLen(Own)) + Format(StrLen(P)));
        Own += 'o';
        case Log.Mode() of
            1:
                Error('init boom');
            2:
                CurrReport.Quit();
            3:
                begin
                    Row."Code" := 'I';
                    Row.Insert();
                    CurrReport.Quit();
                end;
        end;
    end;

    var
        Log: Codeunit "H8 State Log";
        P: Text;
        Own: Text;

    procedure G(): Text
    begin
        exit(Own + ',' + P);
    end;

    procedure F(): Text
    var
        Row: Record "H8 Row";
    begin
        Row."Code" := 'F';
        Row.Insert();
        P += 'p';
        exit(Own + ',' + P);
    end;
}
