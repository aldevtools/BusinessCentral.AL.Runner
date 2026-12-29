// A Break in OnPreXmlItem and an ORDER without a sorting. Each expected value of the first four tests is the BC 28.5 result of the
// same XmlPort (cells B_DT_C, B_DT_P, V_TopDesc_KeyValDesc, V_LinkFields_KeyValDesc; corpus-pr2583:"REC FG1 R10 Element Row Tests").
// The two KeptAsMain tests are shapes without a cell: they keep main's answer.
codeunit 98017 "G1E Set"
{
    SingleInstance = true;

    var
        Seen: Text;

    procedure Add(T: Text)
    begin
        Seen += T + ' ';
    end;

    procedure Fill(Parents: Integer)
    var
        R: Record "G1W Row";
        P: Record "G1W Par";
        I: Integer;
        J: Integer;
    begin
        Seen := '';
        R.DeleteAll();
        P.DeleteAll();
        for I := 1 to Parents do begin
            P.Id := I;
            P.Insert();
        end;
        for I := 1 to Parents do
            for J := 1 to 3 do begin
                R.Id := I * 10 + J;
                R.ParentId := I;
                R.Val := 1 + (J mod 3);
                R.Insert();
            end;
    end;

    procedure Finish(var Blob: Record "G1C Blob" temporary): Text
    var
        InS: InStream;
        Line: Text;
        Doc: Text;
        Tab: Text[1];
    begin
        Tab[1] := 9;
        Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            Line := DelChr(Line, '<>', ' ' + Tab);
            if (Line <> '') and (StrPos(Line, '<?xml') = 0) then
                Doc += Line;
        end;
        exit(Seen + '#' + Doc);
    end;
}

xmlport 98017 "G1E Break"
{
    Direction = Export;
    UseRequestPage = false;
    Encoding = UTF8;
    schema
    {
        textelement(R)
        {
            textelement(Y)
            {
                trigger OnBeforePassVariable()
                begin
                    S.Add('Y');
                    Y := 'y';
                end;
            }
            tableelement(P; "G1W Par")
            {
                fieldelement(K; P.Id) { }
                textelement(T0)
                {
                    trigger OnBeforePassVariable()
                    begin
                        S.Add('T0');
                        T0 := 't0';
                    end;
                }
                tableelement(C; "G1W Row")
                {
                    MinOccurs = Once;
                    MaxOccurs = Unbounded;
                    fieldelement(CI; C.Id) { }

                    trigger OnPreXmlItem()
                    begin
                        S.Add('preC');
                        if (BreakIn = 'C') and (P.Id in [0, 2]) then
                            currXMLport.Break();
                    end;

                    trigger OnAfterGetRecord()
                    begin
                        S.Add('C' + Format(C.Id));
                    end;
                }
                tableelement(D; "G1W Row")
                {
                    MinOccurs = Once;
                    MaxOccurs = Unbounded;
                    fieldelement(DI; D.Id) { }

                    trigger OnPreXmlItem()
                    begin
                        S.Add('preD');
                    end;

                    trigger OnAfterGetRecord()
                    begin
                        S.Add('D' + Format(D.Id));
                    end;
                }
                textelement(A)
                {
                    trigger OnBeforePassVariable()
                    begin
                        S.Add('A');
                        A := 'a';
                    end;
                }

                trigger OnPreXmlItem()
                begin
                    S.Add('preP');
                    if BreakIn = 'P' then
                        currXMLport.Break();
                end;

                trigger OnAfterGetRecord()
                begin
                    S.Add('| P' + Format(P.Id));
                end;
            }
            textelement(Z)
            {
                trigger OnBeforePassVariable()
                begin
                    S.Add('Z');
                    Z := 'z';
                end;
            }
            textelement(Z2)
            {
                trigger OnBeforePassVariable()
                begin
                    S.Add('Z2');
                    Z2 := 'z2';
                end;
            }
            tableelement(E; "G1W Row")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                fieldelement(EI; E.Id) { }

                trigger OnPreXmlItem()
                begin
                    S.Add('preE');
                end;

                trigger OnAfterGetRecord()
                begin
                    S.Add('E' + Format(E.Id));
                end;
            }
        }
    }

    trigger OnPostXmlPort()
    begin
        S.Add('| post');
    end;

    var
        S: Codeunit "G1E Set";
        BreakIn: Text;

    procedure Setup(NewBreakIn: Text)
    begin
        BreakIn := NewBreakIn;
    end;
}

xmlport 98018 "G1E Top Desc"
{
    Direction = Export;
    UseRequestPage = false;
    Encoding = UTF8;
    schema
    {
        textelement(R)
        {
            tableelement(C; "G1W Row")
            {
                SourceTableView = order(descending);
                fieldelement(I; C.Id) { }

                trigger OnPreXmlItem()
                begin
                    S.Add('pre(' + C.CurrentKey() + ' ' + Format(C.Ascending()) + ')');
                end;
            }
        }
    }

    var
        S: Codeunit "G1E Set";
}

xmlport 98019 "G1E Link Desc"
{
    Direction = Export;
    UseRequestPage = false;
    Encoding = UTF8;
    schema
    {
        textelement(R)
        {
            tableelement(P; "G1W Par")
            {
                fieldelement(K; P.Id) { }
                tableelement(C; "G1W Row")
                {
                    LinkTable = P;
                    LinkFields = ParentId = field(Id);
                    SourceTableView = order(descending);
                    fieldelement(I; C.Id) { }

                    trigger OnPreXmlItem()
                    begin
                        S.Add('pre(' + C.CurrentKey() + ' ' + Format(C.Ascending()) + ')');
                    end;
                }
            }
        }
    }

    var
        S: Codeunit "G1E Set";
}

// The breaking element stands in a text element that is not the root: no cell.
xmlport 98020 "G1E Break Deep"
{
    Direction = Export;
    UseRequestPage = false;
    Encoding = UTF8;
    schema
    {
        textelement(R)
        {
            textelement(N)
            {
                tableelement(C; "G1W Row")
                {
                    fieldelement(I; C.Id) { }

                    trigger OnPreXmlItem()
                    begin
                        S.Add('preC');
                        currXMLport.Break();
                    end;
                }
                textelement(A)
                {
                    trigger OnBeforePassVariable()
                    begin
                        S.Add('A');
                        A := 'a';
                    end;
                }
            }
        }
    }

    var
        S: Codeunit "G1E Set";
}

codeunit 98018 "G1E Tests"
{
    Subtype = Test;

    [Test]
    procedure Break_EndsContentOfParent()
    var
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1E Break";
        OutS: OutStream;
        Trace: Text;
        Doc: Text;
        Rows: Text;
        C: Text;
        D: Text;
        E: Text;
        I: Integer;
        J: Integer;
    begin
        S.Fill(3);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        X.Setup('C');
        X.Export();
        for I := 1 to 3 do
            for J := 1 to 3 do begin
                Rows += ' ' + Format(I * 10 + J);
                C += '<C><CI>' + Format(I * 10 + J) + '</CI></C>';
                D += '<D><DI>' + Format(I * 10 + J) + '</DI></D>';
                E += '<E><EI>' + Format(I * 10 + J) + '</EI></E>';
            end;
        Trace := 'Y preP | P1 T0 preC' + Rows.Replace(' ', ' C') + ' preD' + Rows.Replace(' ', ' D') + ' A | P2 T0 preC | P3 T0 preC' +
            Rows.Replace(' ', ' C') + ' preD' + Rows.Replace(' ', ' D') + ' A Z Z2 preE' + Rows.Replace(' ', ' E') + ' | post ';
        Doc := '<R><Y>y</Y><P><K>1</K><T0>t0</T0>' + C + D + '<A>a</A></P><P><K>2</K><T0>t0</T0></P><P><K>3</K><T0>t0</T0>' + C + D +
            '<A>a</A></P><Z>z</Z><Z2>z2</Z2>' + E + '</R>';
        Saw(S.Finish(Blob), Trace + '#' + Doc);
    end;

    [Test]
    procedure Break_BelowRootEndsDocument()
    var
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1E Break";
        OutS: OutStream;
    begin
        S.Fill(3);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        X.Setup('P');
        X.Export();
        Saw(S.Finish(Blob), 'Y preP | post #<R><Y>y</Y></R>');
    end;

    [Test]
    procedure Order_OverridesSetTableView()
    var
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        V: Record "G1W Row";
        X: XmlPort "G1E Top Desc";
        OutS: OutStream;
    begin
        S.Fill(2);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        V.SetCurrentKey(Val);
        V.Ascending(false);
        X.SetTableView(V);
        X.Export();
        Saw(S.Finish(Blob),
            'pre(Id No) #<R><C><I>23</I></C><C><I>22</I></C><C><I>21</I></C><C><I>13</I></C><C><I>12</I></C><C><I>11</I></C></R>');
    end;

    [Test]
    procedure Order_OverridesSetTableView_Linked()
    var
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        V: Record "G1W Row";
        X: XmlPort "G1E Link Desc";
        OutS: OutStream;
    begin
        S.Fill(2);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        V.SetCurrentKey(Val);
        V.Ascending(false);
        X.SetTableView(V);
        X.Export();
        Saw(S.Finish(Blob),
            'pre(Id No) pre(Id No) #<R><P><K>1</K><C><I>13</I></C><C><I>12</I></C><C><I>11</I></C></P>' +
            '<P><K>2</K><C><I>23</I></C><C><I>22</I></C><C><I>21</I></C></P></R>');
    end;

    [Test]
    procedure KeptAsMain_BreakInTextElementBelowRoot()
    var
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1E Break Deep";
        OutS: OutStream;
    begin
        S.Fill(1);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        X.Export();
        Saw(S.Finish(Blob), 'preC A #<R><N><A>a</A></N></R>');
    end;

    local procedure Saw(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('saw %1', Got);
    end;
}
