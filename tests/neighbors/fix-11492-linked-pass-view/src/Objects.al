table 78960 "NV Head"
{
    fields { field(1; Id; Integer) { } field(2; Ref; Integer) { } }
    keys { key(PK; Id) { } }
}
table 78961 "NV Line"
{
    fields { field(1; Id; Integer) { } field(2; Parent; Integer) { } field(3; Other; Integer) { } }
    keys { key(PK; Id) { } key(K2; Other) { } }
}
xmlport 78962 "NV Xml"
{
    Direction = Export;
    Format = Xml; Encoding = UTF8;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(H; "NV Head")
            {
                fieldattribute(H0; H.Id) { }
                tableelement(L; "NV Line")
                {
                    LinkTable = H;
                    LinkFields = Parent = field(Id);
                    MinOccurs = Zero;
                    fieldattribute(L0; L.Id) { }
                    trigger OnPreXmlItem()
                    begin
                        S.At('P', L);
                    end;

                    trigger OnAfterGetRecord()
                    begin
                        S.Row(L.Id);
                        S.At('G', L);
                    end;
                }
                trigger OnAfterGetRecord()
                begin
                    S.At('A', L);
                end;
            }
        }
    }
    trigger OnPreXmlPort()
    begin
        S.At('I', L);
    end;

    var
        S: Codeunit "NV State";
}
xmlport 78963 "NV Text"
{
    Direction = Export;
    Format = VariableText; TextEncoding = UTF8;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(H; "NV Head")
            {
                fieldelement(H0; H.Id) { }
                tableelement(L; "NV Line")
                {
                    LinkTable = H;
                    LinkFields = Parent = field(Id);
                    MinOccurs = Zero;
                    fieldelement(L0; L.Id) { }
                    trigger OnPreXmlItem()
                    begin
                        S.At('P', L);
                    end;

                    trigger OnAfterGetRecord()
                    begin
                        S.Row(L.Id);
                        S.At('G', L);
                    end;
                }
                trigger OnAfterGetRecord()
                begin
                    S.At('A', L);
                end;
            }
        }
    }
    trigger OnPreXmlPort()
    begin
        S.At('I', L);
    end;

    var
        S: Codeunit "NV State";
}
xmlport 78964 "NV View"
{
    Direction = Export;
    Format = Xml; Encoding = UTF8;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(H; "NV Head")
            {
                fieldattribute(H0; H.Id) { }
                tableelement(L; "NV Line")
                {
                    LinkTable = H;
                    LinkFields = Parent = field(Id);
                    MinOccurs = Zero;
                    SourceTableView = sorting(Other) where(Id = filter(<> 120));
                    fieldattribute(L0; L.Id) { }
                    trigger OnPreXmlItem()
                    begin
                        S.At('P', L);
                    end;

                    trigger OnAfterGetRecord()
                    begin
                        S.Row(L.Id);
                        S.At('G', L);
                    end;
                }
                trigger OnAfterGetRecord()
                begin
                    S.At('A', L);
                end;
            }
        }
    }
    trigger OnPreXmlPort()
    begin
        S.At('I', L);
    end;

    procedure HeldFilters(): Text
    begin
        exit(L.GetFilters());
    end;

    var
        S: Codeunit "NV State";
}
codeunit 78965 "NV State"
{
    SingleInstance = true;

    var
        Where: Text;
        What: Text;
        Log: Text;
        Hits: Integer;
        First: Integer;
        Last: Integer;

    procedure Start(NewWhere: Text; NewWhat: Text; NewFirst: Integer; NewLast: Integer)
    begin
        Where := NewWhere;
        What := NewWhat;
        First := NewFirst;
        Last := NewLast;
        Hits := 0;
        Log := '';
    end;

    procedure Row(Id: Integer)
    begin
        Log += Format(Id) + ' ';
    end;

    procedure At(Here: Text; var L: Record "NV Line")
    begin
        if Here <> Where then
            exit;
        Hits += 1;
        if Hits in [First .. Last] then
            Act(What, L);
    end;

    procedure AtHead(var H: Record "NV Head"; var L: Record "NV Line")
    begin
        if What <> 'HeadRef' then begin
            At('P', L);
            exit;
        end;
        Hits += 1;
        if Hits in [First .. Last] then
            H.Ref := 20;
    end;

    procedure Held(var L: Record "NV Line")
    begin
        Log += 'held ' + Format(L.Count()) + ' ';
    end;

    procedure Act(Name: Text; var L: Record "NV Line")
    var
        Other: Record "NV Line";
    begin
        if Name.StartsWith('Same ') or Name.StartsWith('Other ') then begin
            ReadSecond(Name.StartsWith('Same '), Name.Substring(Name.IndexOf(' ') + 1), L);
            exit;
        end;
        case Name of
            'Filter':
                begin
                    L.SetFilter(Id, '<>220');
                end;
            'Group2Filter':
                begin
                    L.FilterGroup(2);
                    L.SetFilter(Id, '<>220');
                    L.FilterGroup(0);
                end;
            'Group2FilterStay':
                begin
                    L.FilterGroup(2);
                    L.SetFilter(Id, '<>220');
                end;
            'Group2Stay':
                begin
                    L.FilterGroup(2);
                end;
            'Group2FilterKey':
                begin
                    L.FilterGroup(2);
                    L.SetFilter(Id, '<>220');
                    L.FilterGroup(0);
                    L.SetCurrentKey(Other);
                end;
            'Group4':
                begin
                    L.FilterGroup(4);
                end;
            'Group2FilterGroup4':
                begin
                    L.FilterGroup(2);
                    L.SetFilter(Id, '<>220');
                    L.FilterGroup(4);
                end;
            'LinkRange':
                begin
                    L.SetRange(Parent, 20);
                end;
            'Group2FilterLinkText':
                begin
                    L.FilterGroup(2);
                    L.SetFilter(Id, '<>220');
                    L.FilterGroup(0);
                    L.SetFilter(Parent, '20');
                end;
            'Group2FilterLinkEnds':
                begin
                    L.FilterGroup(2);
                    L.SetFilter(Id, '<>220');
                    L.FilterGroup(0);
                    L.SetFilter(Parent, '20..20');
                end;
            'FilterThenGroup2Filter':
                case Hits of
                    2:
                        L.SetFilter(Id, '<>220');
                    4:
                        begin
                            L.FilterGroup(2);
                            L.SetFilter(Id, '<>210');
                            L.FilterGroup(0);
                        end;
                end;
            'Key':
                begin
                    L.SetCurrentKey(Other);
                end;
            'Descending':
                begin
                    L.Ascending(false);
                end;
            'KeyBack':
                if Hits = 1 then
                    L.SetCurrentKey(Other)
                else
                    L.SetCurrentKey(Id);
            'DirectionBack':
                L.Ascending(Hits <> 1);
            'MarkedOnlyBack':
                L.MarkedOnly(Hits = 1);
            'Reset':
                begin
                    L.Reset();
                end;
            'LinkField':
                begin
                    L.SetRange(Parent, 10);
                end;
            'Group4LinkRange':
                begin
                    L.FilterGroup(4);
                    L.SetRange(Parent, 10);
                    L.FilterGroup(0);
                end;
            'Group4IdFilter':
                begin
                    L.FilterGroup(4);
                    L.SetFilter(Id, '<>110');
                    L.FilterGroup(0);
                end;
            'Group4LinkClear':
                begin
                    L.FilterGroup(4);
                    L.SetRange(Parent);
                    L.FilterGroup(0);
                end;
            'LinkClear':
                begin
                    L.SetRange(Parent);
                end;
            'Count':
                begin
                    Log += '[n' + Format(L.Count()) + ']';
                end;
            'Read':
                begin
                    Log += '[' + L.GetFilters() + '|' + Format(L.HasFilter(), 0, 9) + ']';
                end;
            'CopyRead':
                begin
                    Other.Copy(L);
                    Log += '[' + Other.GetFilters() + '|' + Format(Other.Count()) + ']';
                end;
        end;
    end;

    // The filter of pass 1 hides no row of pass 2 (Same) or some of them; pass 2 reads the rows and then takes the filter away.
    local procedure ReadSecond(Same: Boolean; Reader: Text; var L: Record "NV Line")
    begin
        if Hits = 1 then begin
            case true of
                Same:
                    L.SetFilter(Id, '<>110');
                Reader = 'IsEmpty':
                    L.SetFilter(Id, '<>210&<>220');
                else
                    L.SetFilter(Id, '<>220');
            end;
            exit;
        end;
        case Reader of
            'Count':
                Log += '[n' + Format(L.Count()) + ']';
            'IsEmpty':
                Log += '[e' + Format(L.IsEmpty(), 0, 9) + ']';
            'Walk':
                if L.FindSet() then
                    repeat
                        Log += '[' + Format(L.Id) + ']';
                    until L.Next() = 0;
            'FindLast':
                if L.FindLast() then
                    Log += '[' + Format(L.Id) + ']';
            'CalcSums':
                begin
                    L.CalcSums(Other);
                    Log += '[s' + Format(L.Other) + ']';
                end;
        end;
        L.SetRange(Id);
    end;

    procedure Got(): Text
    begin
        exit(Log);
    end;
}
