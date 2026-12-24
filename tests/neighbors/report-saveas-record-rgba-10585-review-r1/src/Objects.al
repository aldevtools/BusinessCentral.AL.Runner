// Review round 1 neighbors of al-runner issue 10585: the shapes the reviewer named next to the measured trees and declarations (items
// with triggers and variable columns, other links, extra layouts, other record references, other selection states). Each test asserts
// what the Email Message holds: the rgba replace of the layout's static text. Invented names only.
table 98700 "N85 Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(2; Txt; Text[50]) { } field(3; Alt; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 98701 "N85 Kid"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(2; Ref; Integer) { } field(3; Ref2; Integer) { } field(4; Txt; Text[50]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
report 98710 "N85 Decl"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './src/N85Layout01.docx';
    RDLCLayout = './src/N85Rdlc02.rdl';

    dataset
    {
        dataitem(Row; "N85 Row") { column(RowId; Id) { } column(RowTxt; Txt) { } }
    }
}

report 98711 "N85 PC Legacy"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './src/N85Static03.docx';

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }

        }
    }
}

report 98712 "N85 PC Render"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }

        }
    }
    rendering
    {
        layout(L) { Type = Word; LayoutFile = './src/N85Static04.docx'; }
    }
}

report 98713 "N85 Fan Legacy"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './src/N85Static05.docx';

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "N85 Row")
            {
                DataItemLink = Id = field(Id);
                column(LineCol; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }

        }
    }
}

report 98714 "N85 Fan Render"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "N85 Row")
            {
                DataItemLink = Id = field(Id);
                column(LineCol; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }

        }
    }
    rendering
    {
        layout(L) { Type = Word; LayoutFile = './src/N85Static06.docx'; }
    }
}

report 98715 "N85 PC ChildTrigger"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './src/N85Static07.docx';

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
                trigger OnAfterGetRecord() begin end;
            }

        }
    }
}

report 98716 "N85 PC ChildVar"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './src/N85Static08.docx';

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Calc) { }
            }

        }
    }
    var
        Calc: Integer;
}

report 98717 "N85 Fan LineTrigger"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './src/N85Static09.docx';

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "N85 Row")
            {
                DataItemLink = Id = field(Id);
                column(LineCol; Id) { }
                trigger OnAfterGetRecord() begin end;
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }

        }
    }
}

report 98718 "N85 Fan HeadTrigger"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './src/N85Static10.docx';

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "N85 Row")
            {
                DataItemLink = Id = field(Id);
                column(LineCol; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }

            trigger OnAfterGetRecord() begin end;
        }
    }
}

report 98719 "N85 Fan LineVar"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './src/N85Static11.docx';

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "N85 Row")
            {
                DataItemLink = Id = field(Id);
                column(LineCol; Calc) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }

        }
    }
    var
        Calc: Integer;
}

report 98720 "N85 Fan HeadVar"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './src/N85Static12.docx';

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Calc) { }
            dataitem(Line; "N85 Row")
            {
                DataItemLink = Id = field(Id);
                column(LineCol; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }

        }
    }
    var
        Calc: Integer;
}

report 98721 "N85 Fan AltLink"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './src/N85Static13.docx';

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "N85 Kid")
            {
                DataItemLink = Ref2 = field(Alt);
                column(LineCol; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }

        }
    }
}

report 98722 "N85 Fan KidLink"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './src/N85Static14.docx';

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "N85 Kid")
            {
                DataItemLink = Ref = field(Id);
                column(LineCol; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }

        }
    }
}

report 98723 "N85 Fan NoMatch"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './src/N85Static15.docx';

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "N85 Kid")
            {
                DataItemLink = Ref = field(Alt);
                column(LineCol; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }

        }
    }
}

report 98724 "N85 Fan Ancestor"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './src/N85Static16.docx';

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(Mid; "N85 Kid")
            {
                DataItemLink = Ref = field(Id);
                column(MidCol; Id) { }
                dataitem(Grand; "N85 Kid")
            {
                    DataItemLink = Ref = field(Id);
                        DataItemLinkReference = Head;
                    column(GrandCol; Id) { }
            }
            }

        }
    }
}

report 98725 "N85 Fan IntSiblings"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './src/N85Static17.docx';

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(N1; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(N1Col; Number) { }
            }
            dataitem(N2; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(N2Col; Number) { }
            }
            dataitem(N3; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(N3Col; Number) { }
            }

        }
    }
}

report 98726 "N85 Fan Mixed7"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './src/N85Static18.docx';

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "N85 Row")
            {
                DataItemLink = Id = field(Id);
                column(LineCol; Id) { }
            }
            dataitem(KidA; "N85 Kid")
            {
                DataItemLink = Ref = field(Id);
                column(KidACol; Id) { }
            }
            dataitem(KidB; "N85 Kid")
            {
                DataItemLink = Ref2 = field(Alt);
                column(KidBCol; Id) { }
            }
            dataitem(N1; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(N1Col; Number) { }
            }
            dataitem(N2; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(N2Col; Number) { }
            }
            dataitem(N3; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(N3Col; Number) { }
            }
            dataitem(N4; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(N4Col; Number) { }
            }

        }
    }
}

report 98727 "N85 Fan RenderExtraWord"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "N85 Row")
            {
                DataItemLink = Id = field(Id);
                column(LineCol; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }

        }
    }
    rendering
    {
        layout(L) { Type = Word; LayoutFile = './src/N85Static19.docx'; }
        layout(M) { Type = Word; LayoutFile = './src/N85Extra20.docx'; }
    }
}

report 98728 "N85 Fan RenderExtraRdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "N85 Row")
            {
                DataItemLink = Id = field(Id);
                column(LineCol; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }

        }
    }
    rendering
    {
        layout(L) { Type = Word; LayoutFile = './src/N85Static21.docx'; }
        layout(R) { Type = RDLC; LayoutFile = './src/N85Rdlc22.rdl'; }
    }
}

report 98729 "N85 Decl Trigger"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './src/N85Layout23.docx';
    RDLCLayout = './src/N85Rdlc24.rdl';

    dataset
    {
        dataitem(Row; "N85 Row") { column(RowId; Id) { } column(RowTxt; Txt) { } trigger OnAfterGetRecord() begin end; }
    }
}

report 98730 "N85 Decl Var"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './src/N85Layout25.docx';
    RDLCLayout = './src/N85Rdlc26.rdl';

    dataset
    {
        dataitem(Row; "N85 Row") { column(RowId; Calc) { } column(RowTxt; Txt) { } }
    }
    var
        Calc: Integer;
}

codeunit 98750 "N85 Lib"
{
    procedure TenantDocx(): Text
    var
        B64: TextBuilder;
    begin
        B64.Append('UEsDBBQAAAAIAGQPbV0/UOPknAMAACoMAAARAAAAd29yZC9kb2N1bWVudC54bWzVVutP3DgQ/1eifGlPAuzsgy4RuxXdBYRaENoigVSdKm/iTaw6tmV7H9xff+PEedCydClf7hQp9nhmfp7xPOzTj9uCB2uqDZNiHEZHOAyoSGTKRDYOV3Z5OAo/Tk43cSqTVUGFDUBemHijknGYW6tihEyS04KYo4IlWhq5tEeJLJBcLllC0UbqFPVwhMuZ0jKhxgD4lIg1MaGHK35Fk4oKYC6lLogFUmeoIPrHSh0CuiKWLRhn9hGw8XENI8FkLWIPcdgY5FTiyiA/1Bp6n30rlZk/gXJHpCkHG6QwOVOtG3+KBsy8Blm/5MS64GETgmjwthjMNNnA0ALuY35aKRW8svxlxAjvEREH0WjsY8LTPWtLCsJEu/EfHU3ncKPh6wB6PwOo7G3BudRypVo09ja0K/GjwRL0VVg+yF3XzNuM+ZoTBRVYJPFVJqQmCw4WQcgCOPXApXXoOs5Cpo9uVO6n3a9sPrFRJAF5pamhek3DyfXZ/HMwf5jdnd+c3dwF5zezUwTCE/fX5V/thTO//HQWBTpbkPfRQe+gfxD9tRPMLrgfbrWf3Acbl77QQIF8VABNVlaGAXJ8k6ewvCZ8HCacEu2EEsmlrqU28ZJx4F703Fdqoaf4l5qlbprBOJW82m2AMe4I1zImtX6o1AlnxNQGzOXGW2VJ9usiayzt4b5fS4kln5hwtwIw4ciWbHtNlAIacqFKC2Hw+J0r9rbI00dBgDKHgqyhYyqprUEQqe8zmvDv9y49RhgPMHrnDmALXT0fhwiA4huydux5qfNQ8Fui7bfo75LXmBoNYwCl0Ichp2ji2rE/isZxmEylsNBonzuWrquDnZhXlhYv49oqRkn19xFL7rshqnMi3ZLXpsTsxH1NlD1+m866Wih1a8QpxnVmQGHFlm7tBYBVlJGcpR0SUn7KQRXmXeWKS7jKScvr');
        B64.Append('DduMa3VrqgVGT7dFjZm7iu9hev7lS/Ck2H6fx3db+2wqt+vdEPf+o9ncmYLhQNU+wfG9nHj/x/hPKjd/bqtdx5CPfNVtUVVaqKqz3aI7ln2r/n37f4BmHz3b7Q00glt3tvBMTufQ4/FwODjBF+U9pbKv/1SVHkUn7i26iSHu0fGoP/JxVNk1cdpWwgsr+oAjJ6NZllun0x84ciGtlUXL5nTZ4eaUpBQawwc8KvuClLZDZitbkj7eLhNckXgPSyHk3/DugnDoTNBbZhMwtH/cXCCVm+W0unxR++6f/AtQSwMEFAAAAAgAZA9tXfyeaJd4AAAAjAAAABAAAABkb2NQcm9wcy9hcHAueG1sPYwxDsMgEAS/gujtIymiCBm7yQPyBQSHjRTuEJwjPz9UKVczs8t2lY/6YuuZyenbbLRCChwz7U6fkqan3tbFV/tuXLFJxq5GQt366vQhUi1ADwcW3+dh0ICJW/EyZtuBU8oBXxzOgiRwN+YBeAlSxDjV/6dWsP4AUEsDBBQAAAAIAGQPbV0vL4einAEAADEFAAARAAAAd29yZC9zZXR0aW5ncy54bWy1VN1umzAUfhXEfQKptmlCTatKW7ROzXaRvoBjDsnRbB90fAhjT78DCU23SRFr1SsM9vdnPvv69qd3yQE4IoVlupjnaQLBUolht0wbqWYf09ub67aIIKLfYqLrQyy8XaZ7kbrIsmj34E2cUw1BJytib0RfeZd5wz+aembJ10Zwiw6ly67y/EN6oiHV4FCcKGYeLVOkSnpIQVWFFk6PEcFTdI+QT2QbD0EGxYzBqQcKcY91HNn8S9l0cj+SHC6FOHg3rmsX+YS4LXH5hJhirwfUTBZi1B/k3WgQw1n43T9ET9pz1T5FHKgUvsiH0XPn7/+P4OovguimJDlOPeCWDXfPY3hb3O8Csdk6WKYaJ1FHaV/LY7X6URNh9fnBdNRIkp2nNsfeJm0RjFfwH11cU6nFUizj9Hw94GA0kFq4');
        B64.Append('pER6qhhLeOxdb6RzsKIgG/wFd6H82kRBpRwq+QoLFx1A6KW/60Y/djWswEjDEN9KraRvJCuH9RqZie9Dqafl7dSwqoBVAY3AunGCTO2w1V/AlHqfvVY4O5crO19/N78BUEsDBBQAAAAIAGQPbV1uiSdSrAQAABQhAAASAAAAY3VzdG9tWG1sL2l0ZW0ueG1s5VrZbhNJFL3P8xWleQdDdqEQlMSEIIUoAhNmnkYe4hiLpB1sh+XngVO3ulz70ul5G0WOu+uee86pW0unu/Pr5z69oO90Szck6CtNaEFLmtGcGnpOf9JTekxP8C0Qaegj2q8QbWjK0Xta0TU9AmoHZy/ogP6gfTqnMZg+ALsA+i0y7/h4RX+xzgXi8ky0ug0UFdsCx8/QNoPSAjlLfK6BfASeH4iN29gSLQ2rDIAz/Eucv4XKkP7BZwLkDY60kwHtoS9PaAufAfSkW4GffTqiY8fna7Bf8/EtVFZtPTRe5dj4NzheAXnF6LGDVOiX6OuKa6ir+xrog0i7QGSIjEEyp8x9zpWaJPh1NK5hcss6Fxizf1HjGVo+8dyJK4a4uHaMr+zi0pm1cQcuJq7u8/jK7gyRI2G3mHELcTkmU2+XzR6lOD7HegzUnTVzXW436iv4ub7OIcZozmt/hFGSY2Vnj9CywhhKhwYp1ljheTF46aOeu6urCY93rSeFrnGkeXOjcYrjG5yd8d75ORgPHRdrhD8mIYO9Fw2qdyPXlzz+gr5N0KtYH0a8Psb4rLBe5O8FztSctmPCigqOS0+57HBVN9jNZ7zrNzy/G2eux+P+XpbnqNMc4Upzl9XUiLSm4fA1j4G7RUxW5YflzW13+5XKyXMPea7eYdaMs0ouLqecYsz7UOPtq+q9Mob1+d5DVe7MRlG3uG5DnM805BUxwZpuoCR3E4XT7YJ9XLW7kuZNZfnsZ5w9xXoa47dE+C2SLUT5PCfWXx5yhU7XO7EdEU5MMqfzUnXQfbnE+U27D/ho');
        B64.Append('lfE3YmO+HusjqWhaYzlvWH2FXfMc3LfYR9UV3bQLJyIZUzkx/mE7D23ccD2LXd4YNsZ5ynu9jOojmW1a4/2Ue/I9V/TAOVM9sqP+SAyqx8Lf5dN7t78Cy3+d/v92pUNU44rvHZb4UVfV9OyvyX0a6YWLFGusADrsSZr3oZ42OnnaqPa00cPTZidPm9WeNnt42urkaava01YPT9udPG1Xe9ru4Wmnk6edak87PTztdvK0W+1pt4envU6e9qo97UWvIA/b2fyeXOCaO2ds6N3EQj07r1bBv8NM68XuVWtZ825O8P0d14t5RF/FBEcfRzTt3FqVUp9dzXK/08x5Ry/5L8QZrpehBxML9ey8WoVSnw2y3N80a97NKZ9N+KnjNDq7NUKsMaF6yNJNtVSJ0EO5IiWNvMMznE2js19HQkWTk+e+xC40Wt+DLNs7f+0svuZUjkhmpVdjjVpfv6Xxq3VfHtXuXvJ96zYK3avfp+59Kt6/0v9djY/4+3PmfkYjcncyIUs31VLFQg/lGpU06hwe0kd+d3RP6olcbOYZdy46PfNy7A/1VV/DuMv6ipa16/pwxHNXvpv7VKysjS3XNWR+mKP6msb81Ve0pFt6TnmEMTmPPqtUkdjzSp1Tx12qhMaV+5xirBuhd/QBDCe4zuRGw6DSNbeZumrXzwuTUz8b0jp5n6/ap/nxtaSj6dXj5tdrlarhK5crkWN3nyvWPS+UyG5vyuXbpjl9C95AyTb9BlUfq+ebJhJmjNo3bfaZyRo57+FMu/qfhEH1fyUc0G9QSwMEFAAAAAgAZA9tXcvT6o86BQAAvCIAABMAAABjdXN0b21YbWwvaXRlbTIueG1s5VpdUxs3FL3P+RWavCcGY4zToWQAQ/EMYRjqkvYp48TG8QR/1DZp8ufbHl1Zu5JWX8vmLcMY7+qee8/Rlfaupd3//j2mt/SN5vRIgr7ShNa0oRktaUG/0kvap9e0h28By4I+oX0M64KmbH2iLT3Q');
        B64.Append('K6C6OHtLJ/SCjumGRoj0Htg10HfwXPHxlv5knlvY5ZnY8S7AqKKtcfwL2mZgWsNng88DkK8Q5ztso51tg5aPwG9YywTfG7RKhVv4jRCzxZYt92exa5mAb8uoMf6P0bI2tG1wfgeFffqAzwTxHnGke9GiHvKwRx18WtAqeyrwd0xndG71cYD4D3w8B+92l0uNVz4m/h2Ot0COGT2ykAp9UejWIzMA+sTTLmDpw6MV9EnHvuEsTwLxtdXPUfqmeW4xfh+R4xlaPvM4+RmrOD+3L15axb014/0KbIyf3Y3jMtszRI6E2VKOWxUXi1Tm245mjpIfH4t6DtTKmLl2bNvqMri+Ls8pxmjJdWOIUZJjZXoP0bLFGEqFJVIUWOFoKfFSR37suqpU5cjVpNA5inTc2Ghc4fgRZ9dc0b5UxkPbRYFwx6QawaxFrexqZOuSx3+jb7L6+vow5OtjxFX4oqjMak6bNmFYBdulpph39ape4H4z4zvGguf3wprrfrtby+Ix8jiHuEutopwaEeYsY7ic58DNYZNZ+W5os9vtfoV84rH7PFdXmDWjKJONizGHIsZ1qPF2WXWt9GHdeH+AVVbmklG32GqrODdSn6+ICa5p+ftBVhOF0+2CdYx3VUnHDXm50a/Ze4rraYT/EuG2yGhVlBvn0vjlIa/QaVGJTYuwbDJy2C+UB92Xe/51peqAi1Yef8E24vuxPpKMZavP5x2zb1E1bxB7jjqq7uhlu7AsMmLIxxe/v5uHJq5fzGI7rg/ri3nFtV5a9ZH0Llv9/ZQ1+YkzemKdqR6ZVnckWtlj4Vb5cO12r8D0r9OfryqdIhtjXjvIdcd1sQbxj3CO776nFzZSFFgBdLUn4bjP1dSupamdrandQNNBLU0H2ZoOGmjq1NLUydbUaaDpsJamw2xNhw00dWtp6mZr6jbQdFRL01G2pqMGmnq1NPWyNfW8d5DnVTa3J7e45y4ZW9Ve2qp8pl8ug7vCDPP51qq5UeNq');
        B64.Append('LvH9DfeLpYdf2QRbX3s4Td9cllSfbc50v8OR44ou+BfiDPfLqobSVuUz/XIZUn0uken+hqPG1Vzx2YR3LKfe2a0RosBU2atR6rGmMlHVkM5IiiOu8BpnU+/s15YqY+kTj32PKjQs1iCb3cpfK/Nfc8pHBL3CV2MOW1O9qfHLVZ8e1fpa4n2rNwr1s98k700y3jzTPy7HZ/z9JbKe0YjYSqYapR5rKmNVDekcpTjyFJ7SJ37u9ERqR84380p1Njo882LRn6srP4d+lfkZTXPn9eGM5658rvc5mVkTm85rNfLzFOXn1KcvP6Mp3tQ+5RnG5Ma7V6ksvv1K7ZMXO5UJjUv3ORQxb4R+p/eIcIn7TGw0SlQ452akutz586L0yZ8NYZ64zt92u/n+a0lbw1eP7Z/PlcqGy5zORCy6va+Yt18okfWelMsnSEv8PbJlxevelmG9g+0fkusA+UzPfXoi3yfo7zQMeI90zm8x2Gj5zEAi29TF+rhNe1i5v6FD2jee8JtsA97fDzOes165T7yIsO2D6w0zdphtj9+eEIVeM+KA1FsMU953fslP/7QStaurz3x6h/x8sbniA+Slh78jKO2y+pBe/UyzVDosnoaa5+a8UO3q3ZFW9tsjJ/Q/UEsDBBQAAAAAAGQPbV1b5XUDywEAAMsBAAALAAAAX3JlbHMvLnJlbHPvu788P3htbCB2ZXJzaW9uPSIxLjAiIGVuY29kaW5nPSJ1dGYtOCI/PjxSZWxhdGlvbnNoaXBzIHhtbG5zPSJodHRwOi8vc2NoZW1hcy5vcGVueG1sZm9ybWF0cy5vcmcvcGFja2FnZS8yMDA2L3JlbGF0aW9uc2hpcHMiPjxSZWxhdGlvbnNoaXAgVHlwZT0iaHR0cDovL3NjaGVtYXMub3BlbnhtbGZvcm1hdHMub3JnL29mZmljZURvY3VtZW50LzIwMDYvcmVsYXRpb25zaGlwcy9vZmZpY2VEb2N1bWVudCIgVGFy');
        B64.Append('Z2V0PSIvd29yZC9kb2N1bWVudC54bWwiIElkPSJSNTMzZDUyMWY5ZTNlNGEyYiIgLz48UmVsYXRpb25zaGlwIFR5cGU9Imh0dHA6Ly9zY2hlbWFzLm9wZW54bWxmb3JtYXRzLm9yZy9vZmZpY2VEb2N1bWVudC8yMDA2L3JlbGF0aW9uc2hpcHMvZXh0ZW5kZWQtcHJvcGVydGllcyIgVGFyZ2V0PSIvZG9jUHJvcHMvYXBwLnhtbCIgSWQ9IlI1YWYyMmJkZTYwZGI0NDRlIiAvPjwvUmVsYXRpb25zaGlwcz5QSwMEFAAAAAgAZA9tXQqrccXtAAAAVwIAABwAAAB3b3JkL19yZWxzL2RvY3VtZW50LnhtbC5yZWxzxZK/TsMwEIdfxfJOnKRWHFDTLiysVQdW/zknUWs7si/QPhsDj8QrYBiiVGJgQYz3u7vvvuE+3t63+4s7kxeIaQy+o1VRUgJeBzP6vqMz2ruW7nfbA5wl5ok0jFMiecWnjg6I0wNjSQ/gZCrCBD53bIhOYi5jzyapT7IHVpdlw+KaQW+Z5Hid4DfEYO2o4THo2YHHH8AsAWKWT5QcZewBO8peQzRLXmQiJU+mo4e24q3SQhlhG14ZSQn7My09Jwzu+ev24rVkbERwK7Gm1WZTb5SSyvBaif8Vq1dmSt1zIaQtZSm4bPm3Gbt5j90nUEsDBBQAAAAIAGQPbV06WgTEGAEAAO4CAAATAAAAW0NvbnRlbnRfVHlwZXNdLnhtbKWSv07DMBDGXyXyihKHDgihpB2AFTowsFr2JbHwP/kupTwbA4/EK3BJoQOgUtTRvrvv992ne399a1Zb74oNZLQxtOK8qkUBQUdjQ9+KkbryUqyWzcNLAiy4NWArBqJ0JSXqAbzCKiYIXOli9or4mXuZlH5SPchFXV9IHQNBoJImDbFsbqBTo6PidsvfOyyPi+J61zehWqFSclYr4rLcBPMNUsausxpM1KPnkeo5ZpNy1IDI');
        B64.Append('vr2r9hWvbDib5eWv5AwO/4f+3K3iybkHB5twj7jnKLM1UKxVpjvlWU+ymXWOCSUrV6euCpN3A6bkfRNksnAYPkUjEYg4GDyZ/iPoL+WDHvSIFP2jd9IS+D9MHC+0OFJJzte7/ABQSwECFAMUAAAACABkD21dP1Dj5JwDAAAqDAAAEQAAAAAAAAAAAAAApIEAAAAAd29yZC9kb2N1bWVudC54bWxQSwECFAMUAAAACABkD21d/J5ol3gAAACMAAAAEAAAAAAAAAAAAAAApIHLAwAAZG9jUHJvcHMvYXBwLnhtbFBLAQIUAxQAAAAIAGQPbV0vL4einAEAADEFAAARAAAAAAAAAAAAAACkgXEEAAB3b3JkL3NldHRpbmdzLnhtbFBLAQIUAxQAAAAIAGQPbV1uiSdSrAQAABQhAAASAAAAAAAAAAAAAACkgTwGAABjdXN0b21YbWwvaXRlbS54bWxQSwECFAMUAAAACABkD21dy9PqjzoFAAC8IgAAEwAAAAAAAAAAAAAApIEYCwAAY3VzdG9tWG1sL2l0ZW0yLnhtbFBLAQIUAxQAAAAAAGQPbV1b5XUDywEAAMsBAAALAAAAAAAAAAAAAACkgYMQAABfcmVscy8ucmVsc1BLAQIUAxQAAAAIAGQPbV0Kq3HF7QAAAFcCAAAcAAAAAAAAAAAAAACkgXcSAAB3b3JkL19yZWxzL2RvY3VtZW50LnhtbC5yZWxzUEsBAhQDFAAAAAgAZA9tXTpaBMQYAQAA7gIAABMAAAAAAAAAAAAAAKSBnhMAAFtDb250ZW50X1R5cGVzXS54bWxQSwUGAAAAAAgACAABAgAA5xQAAAAA');
        exit(B64.ToText());
    end;

    procedure StaticDocx(): Text
    var
        B64: TextBuilder;
    begin
        B64.Append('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');
        B64.Append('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');
        B64.Append('fCB0CzEUq/VZNBZx1chNLf9XTCzMqtqoslLrSopaVlJ/m/Gr99h/AlBLAwQUAAAACACQgoRdOloExBgBAADuAgAAEwAAAFtDb250ZW50X1R5cGVzXS54bWylkr9OwzAQxl8l8ooShw4IoaQdgBU6MLBa9iWx8D/5LqU8GwOPxCtwSaEDoFLU0b677/fdp3t/fWtWW++KDWS0MbTivKpFAUFHY0PfipG68lKsls3DSwIsuDVgKwaidCUl6gG8wiomCFzpYvaK+Jl7mZR+Uj3IRV1fSB0DQaCSJg2xbG6gU6Oj4nbL3zssj4vietc3oVqhUnJWK+Ky3ATzDVLGrrMaTNSj55HqOWaTctSAyL69q/YVr2w4m+Xlr+QMDv+H/tyt4sm5BwebcI+45yizNVCsVaY75VlPspl1jgklK1enrgqTdwOm5H0TZLJwGD5FIxGIOBg8mf4j6C/lgx70iBT9o3fSEvg/TBwvtDhSSc7Xu/wAUEsBAhQDFAAAAAgAkIKEXYqVCi03AgAAKgcAABEAAAAAAAAAAAAAAIABAAAAAHdvcmQvZG9jdW1lbnQueG1sUEsBAhQDFAAAAAgAkIKEXfyeaJd4AAAAjAAAABAAAAAAAAAAAAAAAIABZgIAAGRvY1Byb3BzL2FwcC54bWxQSwECFAMUAAAACACQgoRdLy+HopwBAAAxBQAAEQAAAAAAAAAAAAAAgAEMAwAAd29yZC9zZXR0aW5ncy54bWxQSwECFAMUAAAACACQgoRddZyYHdEEAADYIQAAEgAAAAAAAAAAAAAAgAHXBAAAY3VzdG9tWG1sL2l0ZW0ueG1sUEsBAhQDFAAAAAgAkIKEXXw1BsKABQAAuiQAABMAAAAAAAAAAAAAAIAB2AkAAGN1c3RvbVhtbC9pdGVtMi54bWxQSwECFAMUAAAACACQgoRdsQdTOeIAAADLAQAACwAAAAAAAAAAAAAAgAGJDwAAX3JlbHMvLnJlbHNQSwECFAMUAAAACACQgoRdnPNWZu4AAABXAgAAHAAAAAAAAAAAAAAAgAGUEAAAd29yZC9fcmVscy9kb2N1bWVudC54bWwucmVsc1BLAQIUAxQAAAAIAJCChF06WgTEGAEAAO4CAAATAAAAAAAAAAAAAACAAbwRAABbQ29udGVudF9UeXBlc10ueG1sUEsFBgAAAAAIAAgAAQIAAAUTAAAAAA==');
        exit(B64.ToText());
    end;

    procedure Rows(N: Integer)
    var
        Row: Record "N85 Row";
        Kid: Record "N85 Kid";
        I: Integer;
    begin
        Row.DeleteAll();
        Kid.DeleteAll();
        for I := 1 to N do begin
            Row.Init();
            Row.Id := I;
            Row.Txt := 'N85ROW' + Format(I);
            Row.Alt := I + 100;
            Row.Insert();
            Kid.Init();
            Kid.Id := I;
            Kid.Ref := I;
            Kid.Ref2 := I + 100;
            Kid.Txt := 'N85KID' + Format(I);
            Kid.Insert();
        end;
    end;

    procedure IsDecl(ReportId: Integer): Boolean
    begin
        exit(ReportId in [Report::"N85 Decl", Report::"N85 Decl Trigger", Report::"N85 Decl Var"]);
    end;

    procedure TempTenant(ReportId: Integer)
    var
        TenantLayout: Record "Tenant Report Layout";
        Selection: Record "Report Layout Selection";
        Base64: Codeunit "Base64 Convert";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        InS: InStream;
        NullGuid: Guid;
    begin
        TempBlob.CreateOutStream(OutS);
        if IsDecl(ReportId) then
            Base64.FromBase64(TenantDocx(), OutS)
        else
            Base64.FromBase64(StaticDocx(), OutS);
        TempBlob.CreateInStream(InS);
        TenantLayout.SetRange("Report ID", ReportId);
        TenantLayout.DeleteAll();
        TenantLayout.Reset();
        TenantLayout.Init();
        TenantLayout."Report ID" := ReportId;
        TenantLayout.Name := '{5B2E8C41-9D7A-4F36-B1C0-2A6E4D8F9C17}';
        TenantLayout."Layout Format" := TenantLayout."Layout Format"::Word;
        TenantLayout.Description := 'N85 user-defined word layout';
        TenantLayout.Layout.ImportStream(InS, 'N85 user-defined word layout');
        TenantLayout.Insert();
        Selection.SetTempLayoutSelectedName('{5B2E8C41-9D7A-4F36-B1C0-2A6E4D8F9C17}', NullGuid);
    end;

    // Temp: 0 no setter call; 1 a temporary Word tenant layout; 2 an empty temporary selection; 3 the tenant layout, then cleared by an empty one.
    procedure SetTemp(ReportId: Integer; Temp: Integer)
    var
        Selection: Record "Report Layout Selection";
        NullGuid: Guid;
    begin
        case Temp of
            1:
                TempTenant(ReportId);
            2:
                Selection.SetTempLayoutSelectedName('', NullGuid);
            3:
                begin
                    TempTenant(ReportId);
                    Selection.SetTempLayoutSelectedName('', NullGuid);
                end;
        end;
    end;

    // Stored: 0 none; 1 RDLC (built-in) of the company; 2 RDLC (built-in) of an empty company; 3 both; 4 Word (built-in) of the company;
    // 5 Word (built-in) of another company; 6 a Tenant Report Layout Selection row naming the layout of the report.
    procedure Store(ReportId: Integer; State: Integer)
    var
        Selection: Record "Report Layout Selection";
        TenantSelection: Record "Tenant Report Layout Selection";
        NullGuid: Guid;
    begin
        Selection.SetRange("Report ID", ReportId);
        Selection.DeleteAll();
        TenantSelection.SetRange("Report ID", ReportId);
        TenantSelection.DeleteAll();
        case State of
            1:
                Row(ReportId, CopyStr(CompanyName(), 1, 30), Selection.Type::"RDLC (built-in)");
            2:
                Row(ReportId, '', Selection.Type::"RDLC (built-in)");
            3:
                begin
                    Row(ReportId, CopyStr(CompanyName(), 1, 30), Selection.Type::"RDLC (built-in)");
                    Row(ReportId, '', Selection.Type::"RDLC (built-in)");
                end;
            4:
                Row(ReportId, CopyStr(CompanyName(), 1, 30), Selection.Type::"Word (built-in)");
            5:
                Row(ReportId, 'Another Company', Selection.Type::"Word (built-in)");
            6:
                begin
                    TenantSelection.Init();
                    TenantSelection."Report ID" := ReportId;
                    TenantSelection."Company Name" := CopyStr(CompanyName(), 1, 30);
                    TenantSelection."Layout Name" := 'N85 Layout';
                    TenantSelection."App ID" := NullGuid;
                    TenantSelection.Insert();
                end;
        end;
    end;

    local procedure Row(ReportId: Integer; Company: Text[30]; TypeValue: Integer)
    var
        Selection: Record "Report Layout Selection";
    begin
        Selection.Init();
        Selection."Report ID" := ReportId;
        Selection."Company Name" := Company;
        Selection.Type := TypeValue;
        Selection."Custom Report Layout Code" := '';
        Selection.Insert();
    end;

    procedure Cleanup(ReportId: Integer)
    var
        Selection: Record "Report Layout Selection";
        TenantSelection: Record "Tenant Report Layout Selection";
        TenantLayout: Record "Tenant Report Layout";
    begin
        Selection.SetRange("Report ID", ReportId);
        Selection.DeleteAll();
        TenantSelection.SetRange("Report ID", ReportId);
        TenantSelection.DeleteAll();
        TenantLayout.SetRange("Report ID", ReportId);
        TenantLayout.DeleteAll();
        Selection.ClearTempLayoutSelected();
    end;

    // Rec: 0 the head table filtered to row 1; 1 the head table unfiltered; 2 the child table unfiltered; 3 the child table filtered to row 1;
    // 4 the head table filtered to a row that does not exist.
    procedure Record_(var RecRef: RecordRef; Rec: Integer)
    var
        Row: Record "N85 Row";
        Kid: Record "N85 Kid";
    begin
        case Rec of
            0:
                begin
                    Row.SetRange(Id, 1);
                    RecRef.GetTable(Row);
                end;
            1:
                RecRef.GetTable(Row);
            2:
                RecRef.GetTable(Kid);
            3:
                begin
                    Kid.SetRange(Id, 1);
                    RecRef.GetTable(Kid);
                end;
            4:
                begin
                    Row.SetRange(Id, 99);
                    RecRef.GetTable(Row);
                end;
        end;
    end;

    // The four forms: 0 the answer used, 1 a statement, 2 a statement with a RecordRef, 3 the answer used with a RecordRef.
    // Save errors are kept in LastErr, so a test shows what BC raised.
    procedure Save(ReportId: Integer; Form: Integer; Rec: Integer; var TempBlob: Codeunit "Temp Blob"; var Outcome: Text)
    begin
        Outcome := '';
        if not TrySave(ReportId, Form, Rec, TempBlob) then
            Outcome := 'save raised: ' + GetLastErrorText();
    end;

    [TryFunction]
    local procedure TrySave(ReportId: Integer; Form: Integer; Rec: Integer; var TempBlob: Codeunit "Temp Blob")
    var
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Record_(RecRef, Rec);
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        case Form of
            0:
                Ok := Report.SaveAs(ReportId, '', ReportFormat::Html, OutS);
            1:
                Report.SaveAs(ReportId, '', ReportFormat::Html, OutS);
            2:
                Report.SaveAs(ReportId, '', ReportFormat::Html, OutS, RecRef);
            3:
                Ok := Report.SaveAs(ReportId, '', ReportFormat::Html, OutS, RecRef);
        end;
        if (Form in [0, 3]) and not Ok then
            Error('the answer was false');
    end;

    // The e-mail body: Email Message.Create, then GetBody. The test passes when the layout's rgba(1,2,3,1) came back as rgb(1, 2, 3).
    procedure Body(var TempBlob: Codeunit "Temp Blob"): Text
    var
        Msg: Codeunit "Email Message";
        InS: InStream;
        Text: Text;
    begin
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        InS.Read(Text);
        Msg.Create('n85@contoso.com', 'N85 subject', Text, true);
        exit(Msg.GetBody());
    end;
}

codeunit 98751 "N85 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "N85 Lib";

    // Rows(2), the stored state, the temporary selection, the save in the form with the record reference, and the check of the body.
    local procedure Run(ReportId: Integer; Form: Integer; Temp: Integer; Stored: Integer; Rec: Integer)
    var
        TempBlob: Codeunit "Temp Blob";
        Outcome: Text;
        Got: Text;
    begin
        Lib.Rows(2);
        Lib.Cleanup(ReportId);
        Lib.Store(ReportId, Stored);
        Lib.SetTemp(ReportId, Temp);
        Lib.Save(ReportId, Form, Rec, TempBlob, Outcome);
        if Outcome <> '' then
            Error('N85 %1', Outcome);
        Got := Lib.Body(TempBlob);
        Lib.Cleanup(ReportId);
    end;

    [Test] procedure PcLegacy_UsedPlain() begin Run(Report::"N85 PC Legacy", 0, 0, 0, 0); end;
    [Test] procedure PcLegacy_SelectionsForm() begin Run(Report::"N85 PC Legacy", 2, 2, 0, 0); end;
    [Test] procedure FanLegacy_UsedPlain() begin Run(Report::"N85 Fan Legacy", 0, 0, 0, 0); end;
    [Test] procedure FanLegacy_SelectionsForm() begin Run(Report::"N85 Fan Legacy", 2, 2, 0, 0); end;
    [Test] procedure PcRender_SelectionsForm() begin Run(Report::"N85 PC Render", 2, 2, 0, 0); end;
    [Test] procedure FanRender_UsedPlain() begin Run(Report::"N85 Fan Render", 0, 0, 0, 0); end;
    [Test] procedure FanRender_SelectionsForm() begin Run(Report::"N85 Fan Render", 2, 2, 0, 0); end;
    [Test] procedure Decl_StatementPlain() begin Run(Report::"N85 Decl", 1, 1, 0, 0); end;
    [Test] procedure Decl_StatementRecord() begin Run(Report::"N85 Decl", 2, 1, 0, 0); end;
    [Test] procedure Decl_UsedRecord() begin Run(Report::"N85 Decl", 3, 1, 0, 0); end;
    [Test] procedure Decl_UsedPlain() begin Run(Report::"N85 Decl", 0, 1, 0, 0); end;
    [Test] procedure PcChildTrigger_UsedPlain() begin Run(Report::"N85 PC ChildTrigger", 0, 0, 0, 0); end;
    [Test] procedure PcChildTrigger_SelectionsForm() begin Run(Report::"N85 PC ChildTrigger", 2, 2, 0, 0); end;
    [Test] procedure PcChildVar_UsedPlain() begin Run(Report::"N85 PC ChildVar", 0, 0, 0, 0); end;
    [Test] procedure PcChildVar_SelectionsForm() begin Run(Report::"N85 PC ChildVar", 2, 2, 0, 0); end;
    [Test] procedure FanLineTrigger_UsedPlain() begin Run(Report::"N85 Fan LineTrigger", 0, 0, 0, 0); end;
    [Test] procedure FanLineTrigger_SelectionsForm() begin Run(Report::"N85 Fan LineTrigger", 2, 2, 0, 0); end;
    [Test] procedure FanHeadTrigger_UsedPlain() begin Run(Report::"N85 Fan HeadTrigger", 0, 0, 0, 0); end;
    [Test] procedure FanHeadTrigger_SelectionsForm() begin Run(Report::"N85 Fan HeadTrigger", 2, 2, 0, 0); end;
    [Test] procedure FanLineVar_UsedPlain() begin Run(Report::"N85 Fan LineVar", 0, 0, 0, 0); end;
    [Test] procedure FanLineVar_SelectionsForm() begin Run(Report::"N85 Fan LineVar", 2, 2, 0, 0); end;
    [Test] procedure FanHeadVar_UsedPlain() begin Run(Report::"N85 Fan HeadVar", 0, 0, 0, 0); end;
    [Test] procedure FanHeadVar_SelectionsForm() begin Run(Report::"N85 Fan HeadVar", 2, 2, 0, 0); end;
    [Test] procedure FanAltLink_UsedPlain() begin Run(Report::"N85 Fan AltLink", 0, 0, 0, 0); end;
    [Test] procedure FanAltLink_SelectionsForm() begin Run(Report::"N85 Fan AltLink", 2, 2, 0, 0); end;
    [Test] procedure FanKidLink_UsedPlain() begin Run(Report::"N85 Fan KidLink", 0, 0, 0, 0); end;
    [Test] procedure FanKidLink_SelectionsForm() begin Run(Report::"N85 Fan KidLink", 2, 2, 0, 0); end;
    [Test] procedure FanNoMatch_UsedPlain() begin Run(Report::"N85 Fan NoMatch", 0, 0, 0, 0); end;
    [Test] procedure FanNoMatch_SelectionsForm() begin Run(Report::"N85 Fan NoMatch", 2, 2, 0, 0); end;
    [Test] procedure FanAncestor_UsedPlain() begin Run(Report::"N85 Fan Ancestor", 0, 0, 0, 0); end;
    [Test] procedure FanAncestor_SelectionsForm() begin Run(Report::"N85 Fan Ancestor", 2, 2, 0, 0); end;
    [Test] procedure FanIntSiblings_UsedPlain() begin Run(Report::"N85 Fan IntSiblings", 0, 0, 0, 0); end;
    [Test] procedure FanIntSiblings_SelectionsForm() begin Run(Report::"N85 Fan IntSiblings", 2, 2, 0, 0); end;
    [Test] procedure FanMixed7_UsedPlain() begin Run(Report::"N85 Fan Mixed7", 0, 0, 0, 0); end;
    [Test] procedure FanMixed7_SelectionsForm() begin Run(Report::"N85 Fan Mixed7", 2, 2, 0, 0); end;
    [Test] procedure FanRenderExtraWord_UsedPlain() begin Run(Report::"N85 Fan RenderExtraWord", 0, 0, 0, 0); end;
    [Test] procedure FanRenderExtraWord_SelectionsForm() begin Run(Report::"N85 Fan RenderExtraWord", 2, 2, 0, 0); end;
    [Test] procedure FanRenderExtraRdlc_UsedPlain() begin Run(Report::"N85 Fan RenderExtraRdlc", 0, 0, 0, 0); end;
    [Test] procedure FanRenderExtraRdlc_SelectionsForm() begin Run(Report::"N85 Fan RenderExtraRdlc", 2, 2, 0, 0); end;
    [Test] procedure DeclTrigger_StatementPlain() begin Run(Report::"N85 Decl Trigger", 1, 1, 0, 0); end;
    [Test] procedure DeclTrigger_StatementRecord() begin Run(Report::"N85 Decl Trigger", 2, 1, 0, 0); end;
    [Test] procedure DeclTrigger_UsedRecord() begin Run(Report::"N85 Decl Trigger", 3, 1, 0, 0); end;
    [Test] procedure DeclVar_StatementPlain() begin Run(Report::"N85 Decl Var", 1, 1, 0, 0); end;
    [Test] procedure DeclVar_StatementRecord() begin Run(Report::"N85 Decl Var", 2, 1, 0, 0); end;
    [Test] procedure DeclVar_UsedRecord() begin Run(Report::"N85 Decl Var", 3, 1, 0, 0); end;
    [Test] procedure FanLegacy_SelectionsForm_HeadUnfiltered() begin Run(Report::"N85 Fan Legacy", 2, 2, 0, 1); end;
    [Test] procedure FanKidLink_SelectionsForm_HeadUnfiltered() begin Run(Report::"N85 Fan KidLink", 2, 2, 0, 1); end;
    [Test] procedure Decl_StatementRecord_HeadUnfiltered() begin Run(Report::"N85 Decl", 2, 1, 0, 1); end;
    [Test] procedure Decl_UsedRecord_HeadUnfiltered() begin Run(Report::"N85 Decl", 3, 1, 0, 1); end;
    [Test] procedure FanLegacy_SelectionsForm_ChildUnfiltered() begin Run(Report::"N85 Fan Legacy", 2, 2, 0, 2); end;
    [Test] procedure FanKidLink_SelectionsForm_ChildUnfiltered() begin Run(Report::"N85 Fan KidLink", 2, 2, 0, 2); end;
    [Test] procedure Decl_StatementRecord_ChildUnfiltered() begin Run(Report::"N85 Decl", 2, 1, 0, 2); end;
    [Test] procedure Decl_UsedRecord_ChildUnfiltered() begin Run(Report::"N85 Decl", 3, 1, 0, 2); end;
    [Test] procedure FanLegacy_SelectionsForm_ChildFiltered() begin Run(Report::"N85 Fan Legacy", 2, 2, 0, 3); end;
    [Test] procedure FanKidLink_SelectionsForm_ChildFiltered() begin Run(Report::"N85 Fan KidLink", 2, 2, 0, 3); end;
    [Test] procedure Decl_StatementRecord_ChildFiltered() begin Run(Report::"N85 Decl", 2, 1, 0, 3); end;
    [Test] procedure Decl_UsedRecord_ChildFiltered() begin Run(Report::"N85 Decl", 3, 1, 0, 3); end;
    [Test] procedure FanLegacy_SelectionsForm_HeadNoRow() begin Run(Report::"N85 Fan Legacy", 2, 2, 0, 4); end;
    [Test] procedure FanKidLink_SelectionsForm_HeadNoRow() begin Run(Report::"N85 Fan KidLink", 2, 2, 0, 4); end;
    [Test] procedure Decl_StatementRecord_HeadNoRow() begin Run(Report::"N85 Decl", 2, 1, 0, 4); end;
    [Test] procedure Decl_UsedRecord_HeadNoRow() begin Run(Report::"N85 Decl", 3, 1, 0, 4); end;
    [Test] procedure FanLegacy_UsedRecord() begin Run(Report::"N85 Fan Legacy", 3, 0, 0, 0); end;
    [Test] procedure FanLegacy_StatementPlain() begin Run(Report::"N85 Fan Legacy", 1, 0, 0, 0); end;
    [Test] procedure FanLegacy_UsedRecord_Empty() begin Run(Report::"N85 Fan Legacy", 3, 2, 0, 0); end;
    [Test] procedure FanLegacy_StatementPlain_Empty() begin Run(Report::"N85 Fan Legacy", 1, 2, 0, 0); end;
    [Test] procedure FanLegacy_SelectionsForm_NoSetter() begin Run(Report::"N85 Fan Legacy", 2, 0, 0, 0); end;
    [Test] procedure FanLegacy_UsedPlain_NoSetter() begin Run(Report::"N85 Fan Legacy", 0, 0, 0, 0); end;
    [Test] procedure FanLegacy_SelectionsForm_Empty() begin Run(Report::"N85 Fan Legacy", 2, 2, 0, 0); end;
    [Test] procedure FanLegacy_UsedPlain_Empty() begin Run(Report::"N85 Fan Legacy", 0, 2, 0, 0); end;
    [Test] procedure FanLegacy_SelectionsForm_TenantGuid() begin Run(Report::"N85 Fan Legacy", 2, 1, 0, 0); end;
    [Test] procedure FanLegacy_UsedPlain_TenantGuid() begin Run(Report::"N85 Fan Legacy", 0, 1, 0, 0); end;
    [Test] procedure FanLegacy_SelectionsForm_ClearedAfterGuid() begin Run(Report::"N85 Fan Legacy", 2, 3, 0, 0); end;
    [Test] procedure FanLegacy_UsedPlain_ClearedAfterGuid() begin Run(Report::"N85 Fan Legacy", 0, 3, 0, 0); end;
    [Test] procedure FanLegacy_SelectionsForm_StoredRdlcCompany() begin Run(Report::"N85 Fan Legacy", 2, 2, 1, 0); end;
    [Test] procedure FanLegacy_UsedPlain_StoredRdlcCompany() begin Run(Report::"N85 Fan Legacy", 0, 0, 1, 0); end;
    [Test] procedure Decl_StatementRecord_StoredRdlcCompany() begin Run(Report::"N85 Decl", 2, 1, 1, 0); end;
    [Test] procedure FanLegacy_SelectionsForm_StoredRdlcEmptyCompany() begin Run(Report::"N85 Fan Legacy", 2, 2, 2, 0); end;
    [Test] procedure FanLegacy_UsedPlain_StoredRdlcEmptyCompany() begin Run(Report::"N85 Fan Legacy", 0, 0, 2, 0); end;
    [Test] procedure Decl_StatementRecord_StoredRdlcEmptyCompany() begin Run(Report::"N85 Decl", 2, 1, 2, 0); end;
    [Test] procedure FanLegacy_SelectionsForm_StoredRdlcBoth() begin Run(Report::"N85 Fan Legacy", 2, 2, 3, 0); end;
    [Test] procedure FanLegacy_UsedPlain_StoredRdlcBoth() begin Run(Report::"N85 Fan Legacy", 0, 0, 3, 0); end;
    [Test] procedure Decl_StatementRecord_StoredRdlcBoth() begin Run(Report::"N85 Decl", 2, 1, 3, 0); end;
    [Test] procedure FanLegacy_SelectionsForm_StoredWordCompany() begin Run(Report::"N85 Fan Legacy", 2, 2, 4, 0); end;
    [Test] procedure FanLegacy_UsedPlain_StoredWordCompany() begin Run(Report::"N85 Fan Legacy", 0, 0, 4, 0); end;
    [Test] procedure Decl_StatementRecord_StoredWordCompany() begin Run(Report::"N85 Decl", 2, 1, 4, 0); end;
    [Test] procedure FanLegacy_SelectionsForm_StoredWordOtherCompany() begin Run(Report::"N85 Fan Legacy", 2, 2, 5, 0); end;
    [Test] procedure FanLegacy_UsedPlain_StoredWordOtherCompany() begin Run(Report::"N85 Fan Legacy", 0, 0, 5, 0); end;
    [Test] procedure Decl_StatementRecord_StoredWordOtherCompany() begin Run(Report::"N85 Decl", 2, 1, 5, 0); end;
    [Test] procedure FanLegacy_SelectionsForm_StoredTenantRow() begin Run(Report::"N85 Fan Legacy", 2, 2, 6, 0); end;
    [Test] procedure FanLegacy_UsedPlain_StoredTenantRow() begin Run(Report::"N85 Fan Legacy", 0, 0, 6, 0); end;
    [Test] procedure Decl_StatementRecord_StoredTenantRow() begin Run(Report::"N85 Decl", 2, 1, 6, 0); end;
}

report 98740 "N85 KidLink Render"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "N85 Kid")
            {
                DataItemLink = Ref = field(Id);
                column(LineCol; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }

        }
    }
    rendering
    {
        layout(L) { Type = Word; LayoutFile = './src/N85Static14.docx'; }
    }
}

report 98741 "N85 PC KidLink"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './src/N85Static03.docx';

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "N85 Kid")
            {
                DataItemLink = Ref = field(Id);
                column(LineCol; Id) { }
            }

        }
    }
}

report 98742 "N85 Fan RenderExtraExcel"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "N85 Row")
            {
                DataItemLink = Id = field(Id);
                column(LineCol; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }

        }
    }
    rendering
    {
        layout(L) { Type = Word; LayoutFile = './src/N85Static06.docx'; }
        layout(X) { Type = Excel; LayoutFile = './src/N85Extra30.xlsx'; }
    }
}

report 98743 "N85 Fan RenderExtraCustom"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Head; "N85 Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "N85 Row")
            {
                DataItemLink = Id = field(Id);
                column(LineCol; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }

        }
    }
    rendering
    {
        layout(L) { Type = Word; LayoutFile = './src/N85Static06.docx'; }
        layout(X) { Type = Custom; LayoutFile = './src/N85Extra31.txt'; MimeType = 'Application/Report/Custom'; }
    }
}

// Added at the split of the pull request: a child table filtered to no row and an Excel or Custom second layout (BC 28.5 observation).
codeunit 98752 "N85 Split Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "N85 Lib";

    // Form: 0 the answer used, 2 a statement with a RecordRef. Kid: the child table filtered to Id (99 is no row), 0 the head table.
    local procedure Run(ReportId: Integer; Form: Integer; Temp: Integer; KidFilter: Integer)
    var
        Kid: Record "N85 Kid";
        Row: Record "N85 Row";
        RecRef: RecordRef;
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        Got: Text;
    begin
        Lib.Rows(2);
        Lib.Cleanup(ReportId);
        Lib.SetTemp(ReportId, Temp);
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        if KidFilter <> 0 then begin
            Kid.SetRange(Id, KidFilter);
            RecRef.GetTable(Kid);
        end else
            RecRef.GetTable(Row);
        if Form = 0 then begin
            if not Report.SaveAs(ReportId, '', ReportFormat::Html, OutS) then
                Error('N85 the answer was false: %1', GetLastErrorText());
        end else
            Report.SaveAs(ReportId, '', ReportFormat::Html, OutS, RecRef);
        Got := Lib.Body(TempBlob);
        Lib.Cleanup(ReportId);
        if StrPos(Got, 'rgba(1,2,3,1)') > 0 then
            Error('N85 not replaced');
        if StrPos(Got, 'rgb(1, 2, 3)') = 0 then
            Error('N85 no rgb in a body of %1 characters', StrLen(Got));
    end;

    [Test] procedure KidLinkLegacy_KidNoRow() begin Run(Report::"N85 Fan KidLink", 2, 2, 99); end;
    [Test] procedure KidLinkRender_KidNoRow() begin Run(Report::"N85 KidLink Render", 2, 2, 99); end;
    [Test] procedure PcKidLink_KidNoRow() begin Run(Report::"N85 PC KidLink", 2, 2, 99); end;
    [Test] procedure PcKidLink_KidOneRow() begin Run(Report::"N85 PC KidLink", 2, 2, 1); end;
    [Test] procedure PcKidLink_UsedPlain() begin Run(Report::"N85 PC KidLink", 0, 0, 0); end;
    [Test] procedure RenderExtraExcel_SelectionsForm() begin Run(Report::"N85 Fan RenderExtraExcel", 2, 2, 0); end;
    [Test] procedure RenderExtraExcel_UsedPlain() begin Run(Report::"N85 Fan RenderExtraExcel", 0, 0, 0); end;
    [Test] procedure RenderExtraCustom_SelectionsForm() begin Run(Report::"N85 Fan RenderExtraCustom", 2, 2, 0); end;
    [Test] procedure RenderExtraCustom_UsedPlain() begin Run(Report::"N85 Fan RenderExtraCustom", 0, 0, 0); end;
}
