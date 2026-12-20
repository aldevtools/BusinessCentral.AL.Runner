codeunit 50801 "NXE CreateVsAdd Cells"
{
    var
        P: XmlElement;
        Q: XmlElement;
        Doc: XmlDocument;
        HasP: Boolean;
        E1: XmlElement;
        E2: XmlElement;
        E3: XmlElement;
        E4: XmlElement;
        T1: XmlText;
        T2: XmlText;
        T3: XmlText;
        M1: XmlComment;
        M2: XmlComment;
        D1: XmlCData;
        D2: XmlCData;
        I1: XmlProcessingInstruction;
        I2: XmlProcessingInstruction;
        A1: XmlAttribute;
        A2: XmlAttribute;
        A3: XmlAttribute;
        N1: XmlNode;
        L1: XmlNodeList;

    local procedure Reset()
    begin
        HasP := false;
        Q := XmlElement.Create('q');
    end;

    local procedure Snap(El: XmlElement): Text
    var
        T: Text;
        N: XmlNode;
        Types: Text;
    begin
        El.WriteTo(T);
        foreach N in El.GetChildNodes() do
            if N.IsXmlElement() then
                Types += 'E'
            else
                if N.IsXmlText() then
                    Types += 'T'
                else
                    if N.IsXmlCData() then
                        Types += 'D'
                    else
                        if N.IsXmlComment() then
                            Types += 'C'
                        else
                            if N.IsXmlProcessingInstruction() then
                                Types += 'P'
                            else
                                Types += '?';
        exit(Format(El.GetChildNodes().Count()) + '/' + Types + '/' + Format(El.IsEmpty()) + '/' + T);
    end;

    local procedure WriteOf(N: XmlNode): Text
    var
        T: Text;
    begin
        N.WriteTo(T);
        exit(T);
    end;

    local procedure ListW(L: XmlNodeList): Text
    var
        N: XmlNode;
        R: Text;
    begin
        foreach N in L do
            R += '[' + Written(N) + ']';
        exit(R);
    end;

    local procedure Written(N: XmlNode) T: Text
    begin
        if not TryW(N, T) then
            T := '<ERR>';
    end;

    [TryFunction]
    local procedure TryW(N: XmlNode; var T: Text)
    begin
        N.WriteTo(T);
    end;

    local procedure TextOf(Name: Text): Text
    begin
        case Name of
            'T1':
                exit(T1.Value);
            'T2':
                exit(T2.Value);
            'T3':
                exit(T3.Value);
        end;
    end;

    local procedure Mutate(Name: Text)
    begin
        case Name of
            'E1':
                E1.SetAttribute('m', '1');
            'E2':
                E2.SetAttribute('m', '1');
            'E3':
                E3.SetAttribute('m', '1');
            'E4':
                E4.SetAttribute('m', '1');
            'T1':
                T1.Value('MUT');
            'T2':
                T2.Value('MUT');
            'T3':
                T3.Value('MUT');
            'M1':
                M1.Value('MUT');
            'M2':
                M2.Value('MUT');
            'D1':
                D1.Value('MUT');
            'D2':
                D2.Value('MUT');
            'I1':
                I1.SetData('MUT');
            'I2':
                I2.SetData('MUT');
            'A1':
                A1.Value('MUT');
            'A2':
                A2.Value('MUT');
            'A3':
                A3.Value('MUT');
        end;
    end;

    // The value of one cell: what the call gave (result or error), the element, the text variables, the lists, the element after
    // the variables it was given changed (mut=, a node is copied or taken over), the second tree Q and the document Doc.
    local procedure Finish(Ok: Boolean; Used: Text): Text
    var
        Ret: Text;
        Name: Text;
        Mut: Boolean;
    begin
        Ret := 'ok';
        if not Ok then
            Ret := 'ERR ' + GetLastErrorText();
        Ret += '|';
        if HasP and (Ret = 'ok|') then
            Ret += Snap(P);
        foreach Name in Used.Split(',') do begin
            if Name.StartsWith('T') then
                Ret += '|' + Name + '=' + TextOf(Name);
            if Name = 'L1' then
                Ret += '|LW=' + ListW(L1);
        end;
        foreach Name in Used.Split(',') do
            Mutate(Name);
        if HasP and Ret.StartsWith('ok|') then
            Ret += '|mut=' + Snap(P);
        if Used.Contains(',Q,') then
            Ret += '|Q=' + WriteOf(Q.AsXmlNode());
        if Used.Contains(',Doc,') then
            Ret += '|Doc=' + WriteOf(Doc.AsXmlNode());
        exit(Esc(Ret));
    end;

    local procedure Esc(Value: Text): Text
    var
        Cr: Text[1];
        Lf: Text[1];
    begin
        Cr[1] := 13;
        Lf[1] := 10;
        exit(Value.Replace(Cr, '\r').Replace(Lf, '\n'));
    end;

    procedure S_E1N__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_E1N__(AsAdd), ',E1,'));
    end;

    [TryFunction]
    local procedure Run_S_E1N__(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1);
        end else begin
            P := XmlElement.Create('n', E1);
            HasP := true;
        end;
    end;

    procedure S_E1N_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_E1N_e(AsAdd), ',E1,'));
    end;

    [TryFunction]
    local procedure Run_S_E1N_e(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, '');
        end else begin
            P := XmlElement.Create('n', E1, '');
            HasP := true;
        end;
    end;

    procedure S_E1N_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_E1N_x(AsAdd), ',E1,'));
    end;

    [TryFunction]
    local procedure Run_S_E1N_x(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, 'x');
        end else begin
            P := XmlElement.Create('n', E1, 'x');
            HasP := true;
        end;
    end;

    procedure S_E1N_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_E1N_El(AsAdd), ',E1,E3,'));
    end;

    [TryFunction]
    local procedure Run_S_E1N_El(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E3);
        end else begin
            P := XmlElement.Create('n', E1, E3);
            HasP := true;
        end;
    end;

    procedure S_E1N_Tx(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_E1N_Tx(AsAdd), ',E1,T3,'));
    end;

    [TryFunction]
    local procedure Run_S_E1N_Tx(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, T3);
        end else begin
            P := XmlElement.Create('n', E1, T3);
            HasP := true;
        end;
    end;

    procedure S_E1A__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_E1A__(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_E1A__(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1);
        end else begin
            P := XmlElement.Create('n', E1);
            HasP := true;
        end;
    end;

    procedure S_E1A_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_E1A_e(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_E1A_e(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, '');
        end else begin
            P := XmlElement.Create('n', E1, '');
            HasP := true;
        end;
    end;

    procedure S_E1A_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_E1A_x(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_E1A_x(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, 'x');
        end else begin
            P := XmlElement.Create('n', E1, 'x');
            HasP := true;
        end;
    end;

    procedure S_E1A_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_E1A_El(AsAdd), ',E1,E3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_E1A_El(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E3);
        end else begin
            P := XmlElement.Create('n', E1, E3);
            HasP := true;
        end;
    end;

    procedure S_E1A_Tx(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_E1A_Tx(AsAdd), ',E1,T3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_E1A_Tx(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, T3);
        end else begin
            P := XmlElement.Create('n', E1, T3);
            HasP := true;
        end;
    end;

    procedure S_E1R__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_E1R__(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_E1R__(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1);
        end else begin
            P := XmlElement.Create('n', E1);
            HasP := true;
        end;
    end;

    procedure S_E1R_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_E1R_e(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_E1R_e(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, '');
        end else begin
            P := XmlElement.Create('n', E1, '');
            HasP := true;
        end;
    end;

    procedure S_E1R_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_E1R_x(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_E1R_x(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, 'x');
        end else begin
            P := XmlElement.Create('n', E1, 'x');
            HasP := true;
        end;
    end;

    procedure S_E1R_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_E1R_El(AsAdd), ',E1,E3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_E1R_El(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E1.Remove();
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E3);
        end else begin
            P := XmlElement.Create('n', E1, E3);
            HasP := true;
        end;
    end;

    procedure S_E1R_Tx(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_E1R_Tx(AsAdd), ',E1,T3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_E1R_Tx(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E1.Remove();
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, T3);
        end else begin
            P := XmlElement.Create('n', E1, T3);
            HasP := true;
        end;
    end;

    procedure S_E1D__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_E1D__(AsAdd), ',E1,Doc,'));
    end;

    [TryFunction]
    local procedure Run_S_E1D__(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Doc := XmlDocument.Create();
        Doc.Add(E1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1);
        end else begin
            P := XmlElement.Create('n', E1);
            HasP := true;
        end;
    end;

    procedure S_E1D_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_E1D_e(AsAdd), ',E1,Doc,'));
    end;

    [TryFunction]
    local procedure Run_S_E1D_e(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Doc := XmlDocument.Create();
        Doc.Add(E1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, '');
        end else begin
            P := XmlElement.Create('n', E1, '');
            HasP := true;
        end;
    end;

    procedure S_E1D_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_E1D_x(AsAdd), ',E1,Doc,'));
    end;

    [TryFunction]
    local procedure Run_S_E1D_x(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Doc := XmlDocument.Create();
        Doc.Add(E1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, 'x');
        end else begin
            P := XmlElement.Create('n', E1, 'x');
            HasP := true;
        end;
    end;

    procedure S_E1D_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_E1D_El(AsAdd), ',E1,E3,Doc,'));
    end;

    [TryFunction]
    local procedure Run_S_E1D_El(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Doc := XmlDocument.Create();
        Doc.Add(E1);
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E3);
        end else begin
            P := XmlElement.Create('n', E1, E3);
            HasP := true;
        end;
    end;

    procedure S_E1D_Tx(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_E1D_Tx(AsAdd), ',E1,T3,Doc,'));
    end;

    [TryFunction]
    local procedure Run_S_E1D_Tx(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Doc := XmlDocument.Create();
        Doc.Add(E1);
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, T3);
        end else begin
            P := XmlElement.Create('n', E1, T3);
            HasP := true;
        end;
    end;

    procedure S_T1N__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_T1N__(AsAdd), ',T1,'));
    end;

    [TryFunction]
    local procedure Run_S_T1N__(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1);
        end else begin
            P := XmlElement.Create('n', T1);
            HasP := true;
        end;
    end;

    procedure S_T1N_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_T1N_e(AsAdd), ',T1,'));
    end;

    [TryFunction]
    local procedure Run_S_T1N_e(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, '');
        end else begin
            P := XmlElement.Create('n', T1, '');
            HasP := true;
        end;
    end;

    procedure S_T1N_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_T1N_x(AsAdd), ',T1,'));
    end;

    [TryFunction]
    local procedure Run_S_T1N_x(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, 'x');
        end else begin
            P := XmlElement.Create('n', T1, 'x');
            HasP := true;
        end;
    end;

    procedure S_T1N_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_T1N_El(AsAdd), ',T1,E3,'));
    end;

    [TryFunction]
    local procedure Run_S_T1N_El(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, E3);
        end else begin
            P := XmlElement.Create('n', T1, E3);
            HasP := true;
        end;
    end;

    procedure S_T1N_Tx(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_T1N_Tx(AsAdd), ',T1,T3,'));
    end;

    [TryFunction]
    local procedure Run_S_T1N_Tx(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, T3);
        end else begin
            P := XmlElement.Create('n', T1, T3);
            HasP := true;
        end;
    end;

    procedure S_T1A__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_T1A__(AsAdd), ',T1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_T1A__(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1);
        end else begin
            P := XmlElement.Create('n', T1);
            HasP := true;
        end;
    end;

    procedure S_T1A_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_T1A_e(AsAdd), ',T1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_T1A_e(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, '');
        end else begin
            P := XmlElement.Create('n', T1, '');
            HasP := true;
        end;
    end;

    procedure S_T1A_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_T1A_x(AsAdd), ',T1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_T1A_x(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, 'x');
        end else begin
            P := XmlElement.Create('n', T1, 'x');
            HasP := true;
        end;
    end;

    procedure S_T1A_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_T1A_El(AsAdd), ',T1,E3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_T1A_El(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, E3);
        end else begin
            P := XmlElement.Create('n', T1, E3);
            HasP := true;
        end;
    end;

    procedure S_T1A_Tx(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_T1A_Tx(AsAdd), ',T1,T3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_T1A_Tx(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, T3);
        end else begin
            P := XmlElement.Create('n', T1, T3);
            HasP := true;
        end;
    end;

    procedure S_T1R__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_T1R__(AsAdd), ',T1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_T1R__(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        T1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1);
        end else begin
            P := XmlElement.Create('n', T1);
            HasP := true;
        end;
    end;

    procedure S_T1R_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_T1R_e(AsAdd), ',T1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_T1R_e(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        T1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, '');
        end else begin
            P := XmlElement.Create('n', T1, '');
            HasP := true;
        end;
    end;

    procedure S_T1R_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_T1R_x(AsAdd), ',T1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_T1R_x(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        T1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, 'x');
        end else begin
            P := XmlElement.Create('n', T1, 'x');
            HasP := true;
        end;
    end;

    procedure S_T1R_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_T1R_El(AsAdd), ',T1,E3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_T1R_El(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        T1.Remove();
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, E3);
        end else begin
            P := XmlElement.Create('n', T1, E3);
            HasP := true;
        end;
    end;

    procedure S_T1R_Tx(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_T1R_Tx(AsAdd), ',T1,T3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_T1R_Tx(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        T1.Remove();
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, T3);
        end else begin
            P := XmlElement.Create('n', T1, T3);
            HasP := true;
        end;
    end;

    procedure S_M1N__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_M1N__(AsAdd), ',M1,'));
    end;

    [TryFunction]
    local procedure Run_S_M1N__(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(M1);
        end else begin
            P := XmlElement.Create('n', M1);
            HasP := true;
        end;
    end;

    procedure S_M1N_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_M1N_e(AsAdd), ',M1,'));
    end;

    [TryFunction]
    local procedure Run_S_M1N_e(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(M1, '');
        end else begin
            P := XmlElement.Create('n', M1, '');
            HasP := true;
        end;
    end;

    procedure S_M1N_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_M1N_x(AsAdd), ',M1,'));
    end;

    [TryFunction]
    local procedure Run_S_M1N_x(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(M1, 'x');
        end else begin
            P := XmlElement.Create('n', M1, 'x');
            HasP := true;
        end;
    end;

    procedure S_M1N_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_M1N_El(AsAdd), ',M1,E3,'));
    end;

    [TryFunction]
    local procedure Run_S_M1N_El(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(M1, E3);
        end else begin
            P := XmlElement.Create('n', M1, E3);
            HasP := true;
        end;
    end;

    procedure S_M1N_Tx(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_M1N_Tx(AsAdd), ',M1,T3,'));
    end;

    [TryFunction]
    local procedure Run_S_M1N_Tx(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(M1, T3);
        end else begin
            P := XmlElement.Create('n', M1, T3);
            HasP := true;
        end;
    end;

    procedure S_M1A__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_M1A__(AsAdd), ',M1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_M1A__(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        Q.Add(M1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(M1);
        end else begin
            P := XmlElement.Create('n', M1);
            HasP := true;
        end;
    end;

    procedure S_M1A_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_M1A_e(AsAdd), ',M1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_M1A_e(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        Q.Add(M1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(M1, '');
        end else begin
            P := XmlElement.Create('n', M1, '');
            HasP := true;
        end;
    end;

    procedure S_M1A_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_M1A_x(AsAdd), ',M1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_M1A_x(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        Q.Add(M1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(M1, 'x');
        end else begin
            P := XmlElement.Create('n', M1, 'x');
            HasP := true;
        end;
    end;

    procedure S_M1A_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_M1A_El(AsAdd), ',M1,E3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_M1A_El(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        Q.Add(M1);
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(M1, E3);
        end else begin
            P := XmlElement.Create('n', M1, E3);
            HasP := true;
        end;
    end;

    procedure S_M1A_Tx(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_M1A_Tx(AsAdd), ',M1,T3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_M1A_Tx(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        Q.Add(M1);
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(M1, T3);
        end else begin
            P := XmlElement.Create('n', M1, T3);
            HasP := true;
        end;
    end;

    procedure S_M1R__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_M1R__(AsAdd), ',M1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_M1R__(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        Q.Add(M1);
        M1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(M1);
        end else begin
            P := XmlElement.Create('n', M1);
            HasP := true;
        end;
    end;

    procedure S_M1R_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_M1R_e(AsAdd), ',M1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_M1R_e(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        Q.Add(M1);
        M1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(M1, '');
        end else begin
            P := XmlElement.Create('n', M1, '');
            HasP := true;
        end;
    end;

    procedure S_M1R_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_M1R_x(AsAdd), ',M1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_M1R_x(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        Q.Add(M1);
        M1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(M1, 'x');
        end else begin
            P := XmlElement.Create('n', M1, 'x');
            HasP := true;
        end;
    end;

    procedure S_M1R_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_M1R_El(AsAdd), ',M1,E3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_M1R_El(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        Q.Add(M1);
        M1.Remove();
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(M1, E3);
        end else begin
            P := XmlElement.Create('n', M1, E3);
            HasP := true;
        end;
    end;

    procedure S_M1R_Tx(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_M1R_Tx(AsAdd), ',M1,T3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_M1R_Tx(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        Q.Add(M1);
        M1.Remove();
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(M1, T3);
        end else begin
            P := XmlElement.Create('n', M1, T3);
            HasP := true;
        end;
    end;

    procedure S_D1N__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_D1N__(AsAdd), ',D1,'));
    end;

    [TryFunction]
    local procedure Run_S_D1N__(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(D1);
        end else begin
            P := XmlElement.Create('n', D1);
            HasP := true;
        end;
    end;

    procedure S_D1N_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_D1N_e(AsAdd), ',D1,'));
    end;

    [TryFunction]
    local procedure Run_S_D1N_e(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(D1, '');
        end else begin
            P := XmlElement.Create('n', D1, '');
            HasP := true;
        end;
    end;

    procedure S_D1N_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_D1N_x(AsAdd), ',D1,'));
    end;

    [TryFunction]
    local procedure Run_S_D1N_x(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(D1, 'x');
        end else begin
            P := XmlElement.Create('n', D1, 'x');
            HasP := true;
        end;
    end;

    procedure S_D1N_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_D1N_El(AsAdd), ',D1,E3,'));
    end;

    [TryFunction]
    local procedure Run_S_D1N_El(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(D1, E3);
        end else begin
            P := XmlElement.Create('n', D1, E3);
            HasP := true;
        end;
    end;

    procedure S_D1N_Tx(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_D1N_Tx(AsAdd), ',D1,T3,'));
    end;

    [TryFunction]
    local procedure Run_S_D1N_Tx(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(D1, T3);
        end else begin
            P := XmlElement.Create('n', D1, T3);
            HasP := true;
        end;
    end;

    procedure S_D1A__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_D1A__(AsAdd), ',D1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_D1A__(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        Q.Add(D1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(D1);
        end else begin
            P := XmlElement.Create('n', D1);
            HasP := true;
        end;
    end;

    procedure S_D1A_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_D1A_e(AsAdd), ',D1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_D1A_e(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        Q.Add(D1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(D1, '');
        end else begin
            P := XmlElement.Create('n', D1, '');
            HasP := true;
        end;
    end;

    procedure S_D1A_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_D1A_x(AsAdd), ',D1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_D1A_x(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        Q.Add(D1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(D1, 'x');
        end else begin
            P := XmlElement.Create('n', D1, 'x');
            HasP := true;
        end;
    end;

    procedure S_D1A_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_D1A_El(AsAdd), ',D1,E3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_D1A_El(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        Q.Add(D1);
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(D1, E3);
        end else begin
            P := XmlElement.Create('n', D1, E3);
            HasP := true;
        end;
    end;

    procedure S_D1A_Tx(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_D1A_Tx(AsAdd), ',D1,T3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_D1A_Tx(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        Q.Add(D1);
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(D1, T3);
        end else begin
            P := XmlElement.Create('n', D1, T3);
            HasP := true;
        end;
    end;

    procedure S_D1R__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_D1R__(AsAdd), ',D1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_D1R__(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        Q.Add(D1);
        D1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(D1);
        end else begin
            P := XmlElement.Create('n', D1);
            HasP := true;
        end;
    end;

    procedure S_D1R_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_D1R_e(AsAdd), ',D1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_D1R_e(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        Q.Add(D1);
        D1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(D1, '');
        end else begin
            P := XmlElement.Create('n', D1, '');
            HasP := true;
        end;
    end;

    procedure S_D1R_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_D1R_x(AsAdd), ',D1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_D1R_x(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        Q.Add(D1);
        D1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(D1, 'x');
        end else begin
            P := XmlElement.Create('n', D1, 'x');
            HasP := true;
        end;
    end;

    procedure S_D1R_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_D1R_El(AsAdd), ',D1,E3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_D1R_El(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        Q.Add(D1);
        D1.Remove();
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(D1, E3);
        end else begin
            P := XmlElement.Create('n', D1, E3);
            HasP := true;
        end;
    end;

    procedure S_D1R_Tx(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_D1R_Tx(AsAdd), ',D1,T3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_D1R_Tx(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        Q.Add(D1);
        D1.Remove();
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(D1, T3);
        end else begin
            P := XmlElement.Create('n', D1, T3);
            HasP := true;
        end;
    end;

    procedure S_I1N__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_I1N__(AsAdd), ',I1,'));
    end;

    [TryFunction]
    local procedure Run_S_I1N__(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(I1);
        end else begin
            P := XmlElement.Create('n', I1);
            HasP := true;
        end;
    end;

    procedure S_I1N_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_I1N_e(AsAdd), ',I1,'));
    end;

    [TryFunction]
    local procedure Run_S_I1N_e(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(I1, '');
        end else begin
            P := XmlElement.Create('n', I1, '');
            HasP := true;
        end;
    end;

    procedure S_I1N_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_I1N_x(AsAdd), ',I1,'));
    end;

    [TryFunction]
    local procedure Run_S_I1N_x(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(I1, 'x');
        end else begin
            P := XmlElement.Create('n', I1, 'x');
            HasP := true;
        end;
    end;

    procedure S_I1N_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_I1N_El(AsAdd), ',I1,E3,'));
    end;

    [TryFunction]
    local procedure Run_S_I1N_El(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(I1, E3);
        end else begin
            P := XmlElement.Create('n', I1, E3);
            HasP := true;
        end;
    end;

    procedure S_I1N_Tx(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_I1N_Tx(AsAdd), ',I1,T3,'));
    end;

    [TryFunction]
    local procedure Run_S_I1N_Tx(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(I1, T3);
        end else begin
            P := XmlElement.Create('n', I1, T3);
            HasP := true;
        end;
    end;

    procedure S_I1A__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_I1A__(AsAdd), ',I1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_I1A__(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        Q.Add(I1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(I1);
        end else begin
            P := XmlElement.Create('n', I1);
            HasP := true;
        end;
    end;

    procedure S_I1A_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_I1A_e(AsAdd), ',I1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_I1A_e(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        Q.Add(I1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(I1, '');
        end else begin
            P := XmlElement.Create('n', I1, '');
            HasP := true;
        end;
    end;

    procedure S_I1A_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_I1A_x(AsAdd), ',I1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_I1A_x(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        Q.Add(I1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(I1, 'x');
        end else begin
            P := XmlElement.Create('n', I1, 'x');
            HasP := true;
        end;
    end;

    procedure S_I1A_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_I1A_El(AsAdd), ',I1,E3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_I1A_El(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        Q.Add(I1);
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(I1, E3);
        end else begin
            P := XmlElement.Create('n', I1, E3);
            HasP := true;
        end;
    end;

    procedure S_I1A_Tx(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_I1A_Tx(AsAdd), ',I1,T3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_I1A_Tx(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        Q.Add(I1);
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(I1, T3);
        end else begin
            P := XmlElement.Create('n', I1, T3);
            HasP := true;
        end;
    end;

    procedure S_I1R__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_I1R__(AsAdd), ',I1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_I1R__(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        Q.Add(I1);
        I1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(I1);
        end else begin
            P := XmlElement.Create('n', I1);
            HasP := true;
        end;
    end;

    procedure S_I1R_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_I1R_e(AsAdd), ',I1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_I1R_e(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        Q.Add(I1);
        I1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(I1, '');
        end else begin
            P := XmlElement.Create('n', I1, '');
            HasP := true;
        end;
    end;

    procedure S_I1R_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_I1R_x(AsAdd), ',I1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_I1R_x(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        Q.Add(I1);
        I1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(I1, 'x');
        end else begin
            P := XmlElement.Create('n', I1, 'x');
            HasP := true;
        end;
    end;

    procedure S_I1R_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_I1R_El(AsAdd), ',I1,E3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_I1R_El(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        Q.Add(I1);
        I1.Remove();
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(I1, E3);
        end else begin
            P := XmlElement.Create('n', I1, E3);
            HasP := true;
        end;
    end;

    procedure S_I1R_Tx(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_I1R_Tx(AsAdd), ',I1,T3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_I1R_Tx(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        Q.Add(I1);
        I1.Remove();
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(I1, T3);
        end else begin
            P := XmlElement.Create('n', I1, T3);
            HasP := true;
        end;
    end;

    procedure S_A1N__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_A1N__(AsAdd), ',A1,'));
    end;

    [TryFunction]
    local procedure Run_S_A1N__(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(A1);
        end else begin
            P := XmlElement.Create('n', A1);
            HasP := true;
        end;
    end;

    procedure S_A1N_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_A1N_e(AsAdd), ',A1,'));
    end;

    [TryFunction]
    local procedure Run_S_A1N_e(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(A1, '');
        end else begin
            P := XmlElement.Create('n', A1, '');
            HasP := true;
        end;
    end;

    procedure S_A1N_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_A1N_x(AsAdd), ',A1,'));
    end;

    [TryFunction]
    local procedure Run_S_A1N_x(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(A1, 'x');
        end else begin
            P := XmlElement.Create('n', A1, 'x');
            HasP := true;
        end;
    end;

    procedure S_A1N_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_A1N_El(AsAdd), ',A1,E3,'));
    end;

    [TryFunction]
    local procedure Run_S_A1N_El(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(A1, E3);
        end else begin
            P := XmlElement.Create('n', A1, E3);
            HasP := true;
        end;
    end;

    procedure S_A1N_Tx(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_A1N_Tx(AsAdd), ',A1,T3,'));
    end;

    [TryFunction]
    local procedure Run_S_A1N_Tx(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(A1, T3);
        end else begin
            P := XmlElement.Create('n', A1, T3);
            HasP := true;
        end;
    end;

    procedure S_A1A__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_A1A__(AsAdd), ',A1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_A1A__(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        Q.Add(A1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(A1);
        end else begin
            P := XmlElement.Create('n', A1);
            HasP := true;
        end;
    end;

    procedure S_A1A_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_A1A_e(AsAdd), ',A1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_A1A_e(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        Q.Add(A1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(A1, '');
        end else begin
            P := XmlElement.Create('n', A1, '');
            HasP := true;
        end;
    end;

    procedure S_A1A_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_A1A_x(AsAdd), ',A1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_A1A_x(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        Q.Add(A1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(A1, 'x');
        end else begin
            P := XmlElement.Create('n', A1, 'x');
            HasP := true;
        end;
    end;

    procedure S_A1A_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_A1A_El(AsAdd), ',A1,E3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_A1A_El(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        Q.Add(A1);
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(A1, E3);
        end else begin
            P := XmlElement.Create('n', A1, E3);
            HasP := true;
        end;
    end;

    procedure S_A1A_Tx(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_A1A_Tx(AsAdd), ',A1,T3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_A1A_Tx(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        Q.Add(A1);
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(A1, T3);
        end else begin
            P := XmlElement.Create('n', A1, T3);
            HasP := true;
        end;
    end;

    procedure S_A1R__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_A1R__(AsAdd), ',A1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_A1R__(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        Q.Add(A1);
        A1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(A1);
        end else begin
            P := XmlElement.Create('n', A1);
            HasP := true;
        end;
    end;

    procedure S_A1R_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_A1R_e(AsAdd), ',A1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_A1R_e(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        Q.Add(A1);
        A1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(A1, '');
        end else begin
            P := XmlElement.Create('n', A1, '');
            HasP := true;
        end;
    end;

    procedure S_A1R_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_A1R_x(AsAdd), ',A1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_A1R_x(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        Q.Add(A1);
        A1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(A1, 'x');
        end else begin
            P := XmlElement.Create('n', A1, 'x');
            HasP := true;
        end;
    end;

    procedure S_A1R_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_A1R_El(AsAdd), ',A1,E3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_A1R_El(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        Q.Add(A1);
        A1.Remove();
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(A1, E3);
        end else begin
            P := XmlElement.Create('n', A1, E3);
            HasP := true;
        end;
    end;

    procedure S_A1R_Tx(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_A1R_Tx(AsAdd), ',A1,T3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_A1R_Tx(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        Q.Add(A1);
        A1.Remove();
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(A1, T3);
        end else begin
            P := XmlElement.Create('n', A1, T3);
            HasP := true;
        end;
    end;

    procedure S_NEN__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NEN__(AsAdd), ',,'));
    end;

    [TryFunction]
    local procedure Run_S_NEN__(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        N1 := E1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1);
        end else begin
            P := XmlElement.Create('n', N1);
            HasP := true;
        end;
    end;

    procedure S_NEN_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NEN_e(AsAdd), ',,'));
    end;

    [TryFunction]
    local procedure Run_S_NEN_e(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        N1 := E1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, '');
        end else begin
            P := XmlElement.Create('n', N1, '');
            HasP := true;
        end;
    end;

    procedure S_NEN_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NEN_x(AsAdd), ',,'));
    end;

    [TryFunction]
    local procedure Run_S_NEN_x(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        N1 := E1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, 'x');
        end else begin
            P := XmlElement.Create('n', N1, 'x');
            HasP := true;
        end;
    end;

    procedure S_NEA__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NEA__(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_S_NEA__(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        N1 := E1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1);
        end else begin
            P := XmlElement.Create('n', N1);
            HasP := true;
        end;
    end;

    procedure S_NEA_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NEA_e(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_S_NEA_e(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        N1 := E1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, '');
        end else begin
            P := XmlElement.Create('n', N1, '');
            HasP := true;
        end;
    end;

    procedure S_NEA_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NEA_x(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_S_NEA_x(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        N1 := E1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, 'x');
        end else begin
            P := XmlElement.Create('n', N1, 'x');
            HasP := true;
        end;
    end;

    procedure S_NER__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NER__(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_S_NER__(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E1.Remove();
        N1 := E1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1);
        end else begin
            P := XmlElement.Create('n', N1);
            HasP := true;
        end;
    end;

    procedure S_NER_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NER_e(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_S_NER_e(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E1.Remove();
        N1 := E1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, '');
        end else begin
            P := XmlElement.Create('n', N1, '');
            HasP := true;
        end;
    end;

    procedure S_NER_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NER_x(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_S_NER_x(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E1.Remove();
        N1 := E1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, 'x');
        end else begin
            P := XmlElement.Create('n', N1, 'x');
            HasP := true;
        end;
    end;

    procedure S_NED__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NED__(AsAdd), ',Doc,'));
    end;

    [TryFunction]
    local procedure Run_S_NED__(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Doc := XmlDocument.Create();
        Doc.Add(E1);
        N1 := E1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1);
        end else begin
            P := XmlElement.Create('n', N1);
            HasP := true;
        end;
    end;

    procedure S_NED_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NED_e(AsAdd), ',Doc,'));
    end;

    [TryFunction]
    local procedure Run_S_NED_e(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Doc := XmlDocument.Create();
        Doc.Add(E1);
        N1 := E1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, '');
        end else begin
            P := XmlElement.Create('n', N1, '');
            HasP := true;
        end;
    end;

    procedure S_NED_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NED_x(AsAdd), ',Doc,'));
    end;

    [TryFunction]
    local procedure Run_S_NED_x(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Doc := XmlDocument.Create();
        Doc.Add(E1);
        N1 := E1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, 'x');
        end else begin
            P := XmlElement.Create('n', N1, 'x');
            HasP := true;
        end;
    end;

    procedure S_NTN__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NTN__(AsAdd), ',,'));
    end;

    [TryFunction]
    local procedure Run_S_NTN__(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        N1 := T1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1);
        end else begin
            P := XmlElement.Create('n', N1);
            HasP := true;
        end;
    end;

    procedure S_NTN_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NTN_e(AsAdd), ',,'));
    end;

    [TryFunction]
    local procedure Run_S_NTN_e(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        N1 := T1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, '');
        end else begin
            P := XmlElement.Create('n', N1, '');
            HasP := true;
        end;
    end;

    procedure S_NTN_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NTN_x(AsAdd), ',,'));
    end;

    [TryFunction]
    local procedure Run_S_NTN_x(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        N1 := T1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, 'x');
        end else begin
            P := XmlElement.Create('n', N1, 'x');
            HasP := true;
        end;
    end;

    procedure S_NTA__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NTA__(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_S_NTA__(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        N1 := T1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1);
        end else begin
            P := XmlElement.Create('n', N1);
            HasP := true;
        end;
    end;

    procedure S_NTA_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NTA_e(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_S_NTA_e(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        N1 := T1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, '');
        end else begin
            P := XmlElement.Create('n', N1, '');
            HasP := true;
        end;
    end;

    procedure S_NTA_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NTA_x(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_S_NTA_x(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        N1 := T1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, 'x');
        end else begin
            P := XmlElement.Create('n', N1, 'x');
            HasP := true;
        end;
    end;

    procedure S_NTR__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NTR__(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_S_NTR__(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        T1.Remove();
        N1 := T1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1);
        end else begin
            P := XmlElement.Create('n', N1);
            HasP := true;
        end;
    end;

    procedure S_NTR_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NTR_e(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_S_NTR_e(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        T1.Remove();
        N1 := T1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, '');
        end else begin
            P := XmlElement.Create('n', N1, '');
            HasP := true;
        end;
    end;

    procedure S_NTR_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_NTR_x(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_S_NTR_x(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        T1.Remove();
        N1 := T1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, 'x');
        end else begin
            P := XmlElement.Create('n', N1, 'x');
            HasP := true;
        end;
    end;

    procedure S_L0N__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_L0N__(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_S_L0N__(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('e2');
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure S_L0N_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_L0N_e(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_S_L0N_e(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('e2');
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1, '');
        end else begin
            P := XmlElement.Create('n', L1, '');
            HasP := true;
        end;
    end;

    procedure S_L0N_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_L0N_x(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_S_L0N_x(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('e2');
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1, 'x');
        end else begin
            P := XmlElement.Create('n', L1, 'x');
            HasP := true;
        end;
    end;

    procedure S_L0N_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_L0N_El(AsAdd), ',L1,E3,'));
    end;

    [TryFunction]
    local procedure Run_S_L0N_El(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('e2');
        L1 := E2.GetChildNodes();
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1, E3);
        end else begin
            P := XmlElement.Create('n', L1, E3);
            HasP := true;
        end;
    end;

    procedure S_L0A__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_L0A__(AsAdd), ',L1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_L0A__(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure S_L0A_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_L0A_e(AsAdd), ',L1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_L0A_e(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1, '');
        end else begin
            P := XmlElement.Create('n', L1, '');
            HasP := true;
        end;
    end;

    procedure S_L0A_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_L0A_x(AsAdd), ',L1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_L0A_x(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1, 'x');
        end else begin
            P := XmlElement.Create('n', L1, 'x');
            HasP := true;
        end;
    end;

    procedure S_L0A_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_L0A_El(AsAdd), ',L1,E3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_L0A_El(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        L1 := E2.GetChildNodes();
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1, E3);
        end else begin
            P := XmlElement.Create('n', L1, E3);
            HasP := true;
        end;
    end;

    procedure S_L2N__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_L2N__(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_S_L2N__(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('e2');
        E2.Add('c');
        E2.Add(XmlElement.Create('ce'));
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure S_L2N_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_L2N_e(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_S_L2N_e(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('e2');
        E2.Add('c');
        E2.Add(XmlElement.Create('ce'));
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1, '');
        end else begin
            P := XmlElement.Create('n', L1, '');
            HasP := true;
        end;
    end;

    procedure S_L2N_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_L2N_x(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_S_L2N_x(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('e2');
        E2.Add('c');
        E2.Add(XmlElement.Create('ce'));
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1, 'x');
        end else begin
            P := XmlElement.Create('n', L1, 'x');
            HasP := true;
        end;
    end;

    procedure S_L2N_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_L2N_El(AsAdd), ',L1,E3,'));
    end;

    [TryFunction]
    local procedure Run_S_L2N_El(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('e2');
        E2.Add('c');
        E2.Add(XmlElement.Create('ce'));
        L1 := E2.GetChildNodes();
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1, E3);
        end else begin
            P := XmlElement.Create('n', L1, E3);
            HasP := true;
        end;
    end;

    procedure S_L2A__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_L2A__(AsAdd), ',L1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_L2A__(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        E2.Add('c');
        E2.Add(XmlElement.Create('ce'));
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure S_L2A_e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_L2A_e(AsAdd), ',L1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_L2A_e(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        E2.Add('c');
        E2.Add(XmlElement.Create('ce'));
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1, '');
        end else begin
            P := XmlElement.Create('n', L1, '');
            HasP := true;
        end;
    end;

    procedure S_L2A_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_L2A_x(AsAdd), ',L1,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_L2A_x(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        E2.Add('c');
        E2.Add(XmlElement.Create('ce'));
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1, 'x');
        end else begin
            P := XmlElement.Create('n', L1, 'x');
            HasP := true;
        end;
    end;

    procedure S_L2A_El(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_S_L2A_El(AsAdd), ',L1,E3,Q,'));
    end;

    [TryFunction]
    local procedure Run_S_L2A_El(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        E2.Add('c');
        E2.Add(XmlElement.Create('ce'));
        L1 := E2.GetChildNodes();
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1, E3);
        end else begin
            P := XmlElement.Create('n', L1, E3);
            HasP := true;
        end;
    end;

    procedure B_E1N_E2N(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_E2N(AsAdd), ',E1,E2,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_E2N(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E2 := XmlElement.Create('e2');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E2);
        end else begin
            P := XmlElement.Create('n', E1, E2);
            HasP := true;
        end;
    end;

    procedure B_E1N_E2A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_E2A(AsAdd), ',E1,E2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_E2A(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E2);
        end else begin
            P := XmlElement.Create('n', E1, E2);
            HasP := true;
        end;
    end;

    procedure B_E1N_E2R(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_E2R(AsAdd), ',E1,E2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_E2R(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        E2.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E2);
        end else begin
            P := XmlElement.Create('n', E1, E2);
            HasP := true;
        end;
    end;

    procedure B_E1N_E2D(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_E2D(AsAdd), ',E1,E2,Doc,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_E2D(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E2 := XmlElement.Create('e2');
        Doc := XmlDocument.Create();
        Doc.Add(E2);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E2);
        end else begin
            P := XmlElement.Create('n', E1, E2);
            HasP := true;
        end;
    end;

    procedure B_E1N_T2N(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_T2N(AsAdd), ',E1,T2,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_T2N(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        T2 := XmlText.Create('t2');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, T2);
        end else begin
            P := XmlElement.Create('n', E1, T2);
            HasP := true;
        end;
    end;

    procedure B_E1N_T2A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_T2A(AsAdd), ',E1,T2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_T2A(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        T2 := XmlText.Create('t2');
        Q.Add(T2);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, T2);
        end else begin
            P := XmlElement.Create('n', E1, T2);
            HasP := true;
        end;
    end;

    procedure B_E1N_T2R(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_T2R(AsAdd), ',E1,T2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_T2R(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        T2 := XmlText.Create('t2');
        Q.Add(T2);
        T2.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, T2);
        end else begin
            P := XmlElement.Create('n', E1, T2);
            HasP := true;
        end;
    end;

    procedure B_E1N_M1N(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_M1N(AsAdd), ',E1,M1,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_M1N(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        M1 := XmlComment.Create('m1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, M1);
        end else begin
            P := XmlElement.Create('n', E1, M1);
            HasP := true;
        end;
    end;

    procedure B_E1N_M1A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_M1A(AsAdd), ',E1,M1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_M1A(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        M1 := XmlComment.Create('m1');
        Q.Add(M1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, M1);
        end else begin
            P := XmlElement.Create('n', E1, M1);
            HasP := true;
        end;
    end;

    procedure B_E1N_M1R(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_M1R(AsAdd), ',E1,M1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_M1R(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        M1 := XmlComment.Create('m1');
        Q.Add(M1);
        M1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, M1);
        end else begin
            P := XmlElement.Create('n', E1, M1);
            HasP := true;
        end;
    end;

    procedure B_E1N_D1N(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_D1N(AsAdd), ',E1,D1,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_D1N(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        D1 := XmlCData.Create('d1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, D1);
        end else begin
            P := XmlElement.Create('n', E1, D1);
            HasP := true;
        end;
    end;

    procedure B_E1N_D1A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_D1A(AsAdd), ',E1,D1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_D1A(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        D1 := XmlCData.Create('d1');
        Q.Add(D1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, D1);
        end else begin
            P := XmlElement.Create('n', E1, D1);
            HasP := true;
        end;
    end;

    procedure B_E1N_D1R(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_D1R(AsAdd), ',E1,D1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_D1R(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        D1 := XmlCData.Create('d1');
        Q.Add(D1);
        D1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, D1);
        end else begin
            P := XmlElement.Create('n', E1, D1);
            HasP := true;
        end;
    end;

    procedure B_E1N_I1N(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_I1N(AsAdd), ',E1,I1,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_I1N(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, I1);
        end else begin
            P := XmlElement.Create('n', E1, I1);
            HasP := true;
        end;
    end;

    procedure B_E1N_I1A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_I1A(AsAdd), ',E1,I1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_I1A(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        Q.Add(I1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, I1);
        end else begin
            P := XmlElement.Create('n', E1, I1);
            HasP := true;
        end;
    end;

    procedure B_E1N_I1R(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_I1R(AsAdd), ',E1,I1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_I1R(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        Q.Add(I1);
        I1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, I1);
        end else begin
            P := XmlElement.Create('n', E1, I1);
            HasP := true;
        end;
    end;

    procedure B_E1N_A1N(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_A1N(AsAdd), ',E1,A1,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_A1N(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        A1 := XmlAttribute.Create('a1', 'v');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, A1);
        end else begin
            P := XmlElement.Create('n', E1, A1);
            HasP := true;
        end;
    end;

    procedure B_E1N_A1A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_A1A(AsAdd), ',E1,A1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_A1A(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        A1 := XmlAttribute.Create('a1', 'v');
        Q.Add(A1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, A1);
        end else begin
            P := XmlElement.Create('n', E1, A1);
            HasP := true;
        end;
    end;

    procedure B_E1N_A1R(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_A1R(AsAdd), ',E1,A1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_A1R(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        A1 := XmlAttribute.Create('a1', 'v');
        Q.Add(A1);
        A1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, A1);
        end else begin
            P := XmlElement.Create('n', E1, A1);
            HasP := true;
        end;
    end;

    procedure B_E1A_E2N(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1A_E2N(AsAdd), ',E1,E2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1A_E2N(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E2 := XmlElement.Create('e2');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E2);
        end else begin
            P := XmlElement.Create('n', E1, E2);
            HasP := true;
        end;
    end;

    procedure B_E1A_E2A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1A_E2A(AsAdd), ',E1,E2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1A_E2A(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E2);
        end else begin
            P := XmlElement.Create('n', E1, E2);
            HasP := true;
        end;
    end;

    procedure B_E1A_T2N(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1A_T2N(AsAdd), ',E1,T2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1A_T2N(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        T2 := XmlText.Create('t2');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, T2);
        end else begin
            P := XmlElement.Create('n', E1, T2);
            HasP := true;
        end;
    end;

    procedure B_E1A_T2A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1A_T2A(AsAdd), ',E1,T2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1A_T2A(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        T2 := XmlText.Create('t2');
        Q.Add(T2);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, T2);
        end else begin
            P := XmlElement.Create('n', E1, T2);
            HasP := true;
        end;
    end;

    procedure B_E1R_E2N(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1R_E2N(AsAdd), ',E1,E2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1R_E2N(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E1.Remove();
        E2 := XmlElement.Create('e2');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E2);
        end else begin
            P := XmlElement.Create('n', E1, E2);
            HasP := true;
        end;
    end;

    procedure B_E1R_E2A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1R_E2A(AsAdd), ',E1,E2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1R_E2A(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E1.Remove();
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E2);
        end else begin
            P := XmlElement.Create('n', E1, E2);
            HasP := true;
        end;
    end;

    procedure B_E1R_T2N(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1R_T2N(AsAdd), ',E1,T2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1R_T2N(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E1.Remove();
        T2 := XmlText.Create('t2');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, T2);
        end else begin
            P := XmlElement.Create('n', E1, T2);
            HasP := true;
        end;
    end;

    procedure B_E1R_T2A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1R_T2A(AsAdd), ',E1,T2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1R_T2A(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E1.Remove();
        T2 := XmlText.Create('t2');
        Q.Add(T2);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, T2);
        end else begin
            P := XmlElement.Create('n', E1, T2);
            HasP := true;
        end;
    end;

    procedure B_E1N_same(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_same(AsAdd), ',E1,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_same(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E1);
        end else begin
            P := XmlElement.Create('n', E1, E1);
            HasP := true;
        end;
    end;

    procedure B_E1N_same3(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_same3(AsAdd), ',E1,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_same3(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E1, E1);
        end else begin
            P := XmlElement.Create('n', E1, E1, E1);
            HasP := true;
        end;
    end;

    procedure B_E1N_sameX(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1N_sameX(AsAdd), ',E1,'));
    end;

    [TryFunction]
    local procedure Run_B_E1N_sameX(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, 'x', E1);
        end else begin
            P := XmlElement.Create('n', E1, 'x', E1);
            HasP := true;
        end;
    end;

    procedure B_E1A_same(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1A_same(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1A_same(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E1);
        end else begin
            P := XmlElement.Create('n', E1, E1);
            HasP := true;
        end;
    end;

    procedure B_E1A_same3(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1A_same3(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1A_same3(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E1, E1);
        end else begin
            P := XmlElement.Create('n', E1, E1, E1);
            HasP := true;
        end;
    end;

    procedure B_E1A_sameX(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1A_sameX(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1A_sameX(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, 'x', E1);
        end else begin
            P := XmlElement.Create('n', E1, 'x', E1);
            HasP := true;
        end;
    end;

    procedure B_E1R_same(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1R_same(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1R_same(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E1);
        end else begin
            P := XmlElement.Create('n', E1, E1);
            HasP := true;
        end;
    end;

    procedure B_E1R_same3(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1R_same3(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1R_same3(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E1, E1);
        end else begin
            P := XmlElement.Create('n', E1, E1, E1);
            HasP := true;
        end;
    end;

    procedure B_E1R_sameX(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1R_sameX(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_E1R_sameX(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, 'x', E1);
        end else begin
            P := XmlElement.Create('n', E1, 'x', E1);
            HasP := true;
        end;
    end;

    procedure B_E1D_same(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1D_same(AsAdd), ',E1,Doc,'));
    end;

    [TryFunction]
    local procedure Run_B_E1D_same(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Doc := XmlDocument.Create();
        Doc.Add(E1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E1);
        end else begin
            P := XmlElement.Create('n', E1, E1);
            HasP := true;
        end;
    end;

    procedure B_E1D_same3(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1D_same3(AsAdd), ',E1,Doc,'));
    end;

    [TryFunction]
    local procedure Run_B_E1D_same3(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Doc := XmlDocument.Create();
        Doc.Add(E1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E1, E1);
        end else begin
            P := XmlElement.Create('n', E1, E1, E1);
            HasP := true;
        end;
    end;

    procedure B_E1D_sameX(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_E1D_sameX(AsAdd), ',E1,Doc,'));
    end;

    [TryFunction]
    local procedure Run_B_E1D_sameX(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Doc := XmlDocument.Create();
        Doc.Add(E1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, 'x', E1);
        end else begin
            P := XmlElement.Create('n', E1, 'x', E1);
            HasP := true;
        end;
    end;

    procedure B_T1N_E2N(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_E2N(AsAdd), ',T1,E2,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_E2N(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        E2 := XmlElement.Create('e2');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, E2);
        end else begin
            P := XmlElement.Create('n', T1, E2);
            HasP := true;
        end;
    end;

    procedure B_T1N_E2A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_E2A(AsAdd), ',T1,E2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_E2A(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, E2);
        end else begin
            P := XmlElement.Create('n', T1, E2);
            HasP := true;
        end;
    end;

    procedure B_T1N_E2R(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_E2R(AsAdd), ',T1,E2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_E2R(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        E2.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, E2);
        end else begin
            P := XmlElement.Create('n', T1, E2);
            HasP := true;
        end;
    end;

    procedure B_T1N_E2D(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_E2D(AsAdd), ',T1,E2,Doc,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_E2D(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        E2 := XmlElement.Create('e2');
        Doc := XmlDocument.Create();
        Doc.Add(E2);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, E2);
        end else begin
            P := XmlElement.Create('n', T1, E2);
            HasP := true;
        end;
    end;

    procedure B_T1N_T2N(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_T2N(AsAdd), ',T1,T2,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_T2N(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        T2 := XmlText.Create('t2');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, T2);
        end else begin
            P := XmlElement.Create('n', T1, T2);
            HasP := true;
        end;
    end;

    procedure B_T1N_T2A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_T2A(AsAdd), ',T1,T2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_T2A(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        T2 := XmlText.Create('t2');
        Q.Add(T2);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, T2);
        end else begin
            P := XmlElement.Create('n', T1, T2);
            HasP := true;
        end;
    end;

    procedure B_T1N_T2R(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_T2R(AsAdd), ',T1,T2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_T2R(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        T2 := XmlText.Create('t2');
        Q.Add(T2);
        T2.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, T2);
        end else begin
            P := XmlElement.Create('n', T1, T2);
            HasP := true;
        end;
    end;

    procedure B_T1N_M1N(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_M1N(AsAdd), ',T1,M1,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_M1N(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        M1 := XmlComment.Create('m1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, M1);
        end else begin
            P := XmlElement.Create('n', T1, M1);
            HasP := true;
        end;
    end;

    procedure B_T1N_M1A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_M1A(AsAdd), ',T1,M1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_M1A(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        M1 := XmlComment.Create('m1');
        Q.Add(M1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, M1);
        end else begin
            P := XmlElement.Create('n', T1, M1);
            HasP := true;
        end;
    end;

    procedure B_T1N_M1R(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_M1R(AsAdd), ',T1,M1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_M1R(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        M1 := XmlComment.Create('m1');
        Q.Add(M1);
        M1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, M1);
        end else begin
            P := XmlElement.Create('n', T1, M1);
            HasP := true;
        end;
    end;

    procedure B_T1N_D1N(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_D1N(AsAdd), ',T1,D1,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_D1N(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        D1 := XmlCData.Create('d1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, D1);
        end else begin
            P := XmlElement.Create('n', T1, D1);
            HasP := true;
        end;
    end;

    procedure B_T1N_D1A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_D1A(AsAdd), ',T1,D1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_D1A(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        D1 := XmlCData.Create('d1');
        Q.Add(D1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, D1);
        end else begin
            P := XmlElement.Create('n', T1, D1);
            HasP := true;
        end;
    end;

    procedure B_T1N_D1R(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_D1R(AsAdd), ',T1,D1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_D1R(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        D1 := XmlCData.Create('d1');
        Q.Add(D1);
        D1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, D1);
        end else begin
            P := XmlElement.Create('n', T1, D1);
            HasP := true;
        end;
    end;

    procedure B_T1N_I1N(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_I1N(AsAdd), ',T1,I1,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_I1N(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, I1);
        end else begin
            P := XmlElement.Create('n', T1, I1);
            HasP := true;
        end;
    end;

    procedure B_T1N_I1A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_I1A(AsAdd), ',T1,I1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_I1A(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        Q.Add(I1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, I1);
        end else begin
            P := XmlElement.Create('n', T1, I1);
            HasP := true;
        end;
    end;

    procedure B_T1N_I1R(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_I1R(AsAdd), ',T1,I1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_I1R(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        Q.Add(I1);
        I1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, I1);
        end else begin
            P := XmlElement.Create('n', T1, I1);
            HasP := true;
        end;
    end;

    procedure B_T1N_A1N(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_A1N(AsAdd), ',T1,A1,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_A1N(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        A1 := XmlAttribute.Create('a1', 'v');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, A1);
        end else begin
            P := XmlElement.Create('n', T1, A1);
            HasP := true;
        end;
    end;

    procedure B_T1N_A1A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_A1A(AsAdd), ',T1,A1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_A1A(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        A1 := XmlAttribute.Create('a1', 'v');
        Q.Add(A1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, A1);
        end else begin
            P := XmlElement.Create('n', T1, A1);
            HasP := true;
        end;
    end;

    procedure B_T1N_A1R(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_A1R(AsAdd), ',T1,A1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_A1R(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        A1 := XmlAttribute.Create('a1', 'v');
        Q.Add(A1);
        A1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, A1);
        end else begin
            P := XmlElement.Create('n', T1, A1);
            HasP := true;
        end;
    end;

    procedure B_T1A_E2N(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1A_E2N(AsAdd), ',T1,E2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1A_E2N(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        E2 := XmlElement.Create('e2');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, E2);
        end else begin
            P := XmlElement.Create('n', T1, E2);
            HasP := true;
        end;
    end;

    procedure B_T1A_E2A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1A_E2A(AsAdd), ',T1,E2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1A_E2A(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, E2);
        end else begin
            P := XmlElement.Create('n', T1, E2);
            HasP := true;
        end;
    end;

    procedure B_T1A_T2N(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1A_T2N(AsAdd), ',T1,T2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1A_T2N(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        T2 := XmlText.Create('t2');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, T2);
        end else begin
            P := XmlElement.Create('n', T1, T2);
            HasP := true;
        end;
    end;

    procedure B_T1A_T2A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1A_T2A(AsAdd), ',T1,T2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1A_T2A(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        T2 := XmlText.Create('t2');
        Q.Add(T2);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, T2);
        end else begin
            P := XmlElement.Create('n', T1, T2);
            HasP := true;
        end;
    end;

    procedure B_T1R_E2N(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1R_E2N(AsAdd), ',T1,E2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1R_E2N(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        T1.Remove();
        E2 := XmlElement.Create('e2');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, E2);
        end else begin
            P := XmlElement.Create('n', T1, E2);
            HasP := true;
        end;
    end;

    procedure B_T1R_E2A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1R_E2A(AsAdd), ',T1,E2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1R_E2A(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        T1.Remove();
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, E2);
        end else begin
            P := XmlElement.Create('n', T1, E2);
            HasP := true;
        end;
    end;

    procedure B_T1R_T2N(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1R_T2N(AsAdd), ',T1,T2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1R_T2N(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        T1.Remove();
        T2 := XmlText.Create('t2');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, T2);
        end else begin
            P := XmlElement.Create('n', T1, T2);
            HasP := true;
        end;
    end;

    procedure B_T1R_T2A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1R_T2A(AsAdd), ',T1,T2,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1R_T2A(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        T1.Remove();
        T2 := XmlText.Create('t2');
        Q.Add(T2);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, T2);
        end else begin
            P := XmlElement.Create('n', T1, T2);
            HasP := true;
        end;
    end;

    procedure B_T1N_same(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_same(AsAdd), ',T1,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_same(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, T1);
        end else begin
            P := XmlElement.Create('n', T1, T1);
            HasP := true;
        end;
    end;

    procedure B_T1N_same3(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_same3(AsAdd), ',T1,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_same3(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, T1, T1);
        end else begin
            P := XmlElement.Create('n', T1, T1, T1);
            HasP := true;
        end;
    end;

    procedure B_T1N_sameX(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1N_sameX(AsAdd), ',T1,'));
    end;

    [TryFunction]
    local procedure Run_B_T1N_sameX(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, 'x', T1);
        end else begin
            P := XmlElement.Create('n', T1, 'x', T1);
            HasP := true;
        end;
    end;

    procedure B_T1A_same(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1A_same(AsAdd), ',T1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1A_same(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, T1);
        end else begin
            P := XmlElement.Create('n', T1, T1);
            HasP := true;
        end;
    end;

    procedure B_T1A_same3(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1A_same3(AsAdd), ',T1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1A_same3(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, T1, T1);
        end else begin
            P := XmlElement.Create('n', T1, T1, T1);
            HasP := true;
        end;
    end;

    procedure B_T1A_sameX(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1A_sameX(AsAdd), ',T1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1A_sameX(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, 'x', T1);
        end else begin
            P := XmlElement.Create('n', T1, 'x', T1);
            HasP := true;
        end;
    end;

    procedure B_T1R_same(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1R_same(AsAdd), ',T1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1R_same(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        T1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, T1);
        end else begin
            P := XmlElement.Create('n', T1, T1);
            HasP := true;
        end;
    end;

    procedure B_T1R_same3(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1R_same3(AsAdd), ',T1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1R_same3(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        T1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, T1, T1);
        end else begin
            P := XmlElement.Create('n', T1, T1, T1);
            HasP := true;
        end;
    end;

    procedure B_T1R_sameX(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_T1R_sameX(AsAdd), ',T1,Q,'));
    end;

    [TryFunction]
    local procedure Run_B_T1R_sameX(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        T1.Remove();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, 'x', T1);
        end else begin
            P := XmlElement.Create('n', T1, 'x', T1);
            HasP := true;
        end;
    end;

    procedure B_parent_child(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_B_parent_child(AsAdd), ',E1,E2,'));
    end;

    [TryFunction]
    local procedure Run_B_parent_child(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E1.Add(XmlElement.Create('k1'));
        E2 := XmlElement.Create('x');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E2);
        end else begin
            P := XmlElement.Create('n', E1, E2);
            HasP := true;
        end;
    end;

    procedure T_QE(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_T_QE(AsAdd), ',E1,E2,Q,'));
    end;

    [TryFunction]
    local procedure Run_T_QE(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E2);
        end else begin
            P := XmlElement.Create('n', E1, E2);
            HasP := true;
        end;
    end;

    procedure T_QEr(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_T_QEr(AsAdd), ',E2,E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_T_QEr(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E2, E1);
        end else begin
            P := XmlElement.Create('n', E2, E1);
            HasP := true;
        end;
    end;

    procedure T_QQ(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_T_QQ(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_T_QQ(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, Q);
        end else begin
            P := XmlElement.Create('n', E1, Q);
            HasP := true;
        end;
    end;

    procedure T_QQ2(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_T_QQ2(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_T_QQ2(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(Q, E1);
        end else begin
            P := XmlElement.Create('n', Q, E1);
            HasP := true;
        end;
    end;

    procedure T_QQ3(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_T_QQ3(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_T_QQ3(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, Q, Q);
        end else begin
            P := XmlElement.Create('n', E1, Q, Q);
            HasP := true;
        end;
    end;

    procedure C_E3(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_E3(AsAdd), ',E1,E2,E3,'));
    end;

    [TryFunction]
    local procedure Run_C_E3(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E2 := XmlElement.Create('e2');
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E2, E3);
        end else begin
            P := XmlElement.Create('n', E1, E2, E3);
            HasP := true;
        end;
    end;

    procedure C_E3A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_E3A(AsAdd), ',E1,E2,E3,Q,'));
    end;

    [TryFunction]
    local procedure Run_C_E3A(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        E2.Remove();
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E2, E3);
        end else begin
            P := XmlElement.Create('n', E1, E2, E3);
            HasP := true;
        end;
    end;

    procedure C_T3(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_T3(AsAdd), ',T1,T2,T3,'));
    end;

    [TryFunction]
    local procedure Run_C_T3(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        T2 := XmlText.Create('t2');
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, T2, T3);
        end else begin
            P := XmlElement.Create('n', T1, T2, T3);
            HasP := true;
        end;
    end;

    procedure C_T3A(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_T3A(AsAdd), ',T1,T2,T3,Q,'));
    end;

    [TryFunction]
    local procedure Run_C_T3A(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        Q.Add(T1);
        T2 := XmlText.Create('t2');
        Q.Add(T2);
        T2.Remove();
        T3 := XmlText.Create('t3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, T2, T3);
        end else begin
            P := XmlElement.Create('n', T1, T2, T3);
            HasP := true;
        end;
    end;

    procedure C_T2x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_T2x(AsAdd), ',T1,T2,'));
    end;

    [TryFunction]
    local procedure Run_C_T2x(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        T2 := XmlText.Create('t2');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, 'x', T2);
        end else begin
            P := XmlElement.Create('n', T1, 'x', T2);
            HasP := true;
        end;
    end;

    procedure C_Tx2(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_Tx2(AsAdd), ',T1,E2,'));
    end;

    [TryFunction]
    local procedure Run_C_Tx2(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        E2 := XmlElement.Create('e2');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, E2, 'x');
        end else begin
            P := XmlElement.Create('n', T1, E2, 'x');
            HasP := true;
        end;
    end;

    procedure C_Txy(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_Txy(AsAdd), ',T1,'));
    end;

    [TryFunction]
    local procedure Run_C_Txy(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, 'x', 'y');
        end else begin
            P := XmlElement.Create('n', T1, 'x', 'y');
            HasP := true;
        end;
    end;

    procedure C_Exy(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_Exy(AsAdd), ',E1,T2,'));
    end;

    [TryFunction]
    local procedure Run_C_Exy(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        T2 := XmlText.Create('t2');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, 'x', 'y', T2);
        end else begin
            P := XmlElement.Create('n', E1, 'x', 'y', T2);
            HasP := true;
        end;
    end;

    procedure C_ETE(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_ETE(AsAdd), ',E1,T2,E3,'));
    end;

    [TryFunction]
    local procedure Run_C_ETE(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        T2 := XmlText.Create('t2');
        E3 := XmlElement.Create('e3');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, T2, E3);
        end else begin
            P := XmlElement.Create('n', E1, T2, E3);
            HasP := true;
        end;
    end;

    procedure C_EEEE(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_EEEE(AsAdd), ',E1,E2,E3,E4,'));
    end;

    [TryFunction]
    local procedure Run_C_EEEE(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E2 := XmlElement.Create('e2');
        E3 := XmlElement.Create('e3');
        E4 := XmlElement.Create('e4');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E2, E3, E4);
        end else begin
            P := XmlElement.Create('n', E1, E2, E3, E4);
            HasP := true;
        end;
    end;

    procedure C_AEn(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_AEn(AsAdd), ',A1,E1,T1,'));
    end;

    [TryFunction]
    local procedure Run_C_AEn(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        E1 := XmlElement.Create('e1');
        T1 := XmlText.Create('t1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(A1, E1, T1);
        end else begin
            P := XmlElement.Create('n', A1, E1, T1);
            HasP := true;
        end;
    end;

    procedure C_EAn(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_EAn(AsAdd), ',E1,A1,'));
    end;

    [TryFunction]
    local procedure Run_C_EAn(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        A1 := XmlAttribute.Create('a1', 'v');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, A1);
        end else begin
            P := XmlElement.Create('n', E1, A1);
            HasP := true;
        end;
    end;

    procedure C_EAT(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_EAT(AsAdd), ',E1,A1,T1,'));
    end;

    [TryFunction]
    local procedure Run_C_EAT(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        A1 := XmlAttribute.Create('a1', 'v');
        T1 := XmlText.Create('t1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, A1, T1);
        end else begin
            P := XmlElement.Create('n', E1, A1, T1);
            HasP := true;
        end;
    end;

    procedure C_AA(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_AA(AsAdd), ',A1,A2,'));
    end;

    [TryFunction]
    local procedure Run_C_AA(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        A2 := XmlAttribute.Create('a2', 'v');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(A1, A2);
        end else begin
            P := XmlElement.Create('n', A1, A2);
            HasP := true;
        end;
    end;

    procedure C_AAs(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_AAs(AsAdd), ',A1,'));
    end;

    [TryFunction]
    local procedure Run_C_AAs(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(A1, A1);
        end else begin
            P := XmlElement.Create('n', A1, A1);
            HasP := true;
        end;
    end;

    procedure C_EAA(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_EAA(AsAdd), ',E1,A1,A2,'));
    end;

    [TryFunction]
    local procedure Run_C_EAA(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        A1 := XmlAttribute.Create('a1', 'v');
        A2 := XmlAttribute.Create('a2', 'v');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, A1, A2);
        end else begin
            P := XmlElement.Create('n', E1, A1, A2);
            HasP := true;
        end;
    end;

    procedure C_EMDI(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_EMDI(AsAdd), ',E1,M1,D1,I1,'));
    end;

    [TryFunction]
    local procedure Run_C_EMDI(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        M1 := XmlComment.Create('m1');
        D1 := XmlCData.Create('d1');
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, M1, D1, I1);
        end else begin
            P := XmlElement.Create('n', E1, M1, D1, I1);
            HasP := true;
        end;
    end;

    procedure C_TMD(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_TMD(AsAdd), ',T1,M1,D1,'));
    end;

    [TryFunction]
    local procedure Run_C_TMD(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        M1 := XmlComment.Create('m1');
        D1 := XmlCData.Create('d1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, M1, D1);
        end else begin
            P := XmlElement.Create('n', T1, M1, D1);
            HasP := true;
        end;
    end;

    procedure C_NE(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_NE(AsAdd), ',E1,'));
    end;

    [TryFunction]
    local procedure Run_C_NE(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E2 := XmlElement.Create('e2');
        N1 := E2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, N1);
        end else begin
            P := XmlElement.Create('n', E1, N1);
            HasP := true;
        end;
    end;

    procedure C_EN(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_EN(AsAdd), ',E1,'));
    end;

    [TryFunction]
    local procedure Run_C_EN(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E2 := XmlElement.Create('e2');
        N1 := E2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, E1);
        end else begin
            P := XmlElement.Create('n', N1, E1);
            HasP := true;
        end;
    end;

    procedure C_EL(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_EL(AsAdd), ',E1,L1,'));
    end;

    [TryFunction]
    local procedure Run_C_EL(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E2 := XmlElement.Create('p');
        E2.Add('c');
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, L1);
        end else begin
            P := XmlElement.Create('n', E1, L1);
            HasP := true;
        end;
    end;

    procedure C_ELE(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_ELE(AsAdd), ',E1,L1,E3,'));
    end;

    [TryFunction]
    local procedure Run_C_ELE(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E3 := XmlElement.Create('e3');
        E2 := XmlElement.Create('p');
        E2.Add('c');
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, L1, E3);
        end else begin
            P := XmlElement.Create('n', E1, L1, E3);
            HasP := true;
        end;
    end;

    procedure C_ELL(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_ELL(AsAdd), ',E1,L1,'));
    end;

    [TryFunction]
    local procedure Run_C_ELL(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E2 := XmlElement.Create('p');
        E2.Add('c');
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, L1, L1);
        end else begin
            P := XmlElement.Create('n', E1, L1, L1);
            HasP := true;
        end;
    end;

    procedure C_LL(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_LL(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_C_LL(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add('c');
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1, L1);
        end else begin
            P := XmlElement.Create('n', L1, L1);
            HasP := true;
        end;
    end;

    procedure C_TL(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_C_TL(AsAdd), ',T1,L1,'));
    end;

    [TryFunction]
    local procedure Run_C_TL(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        E2 := XmlElement.Create('p');
        E2.Add('c');
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, L1);
        end else begin
            P := XmlElement.Create('n', T1, L1);
            HasP := true;
        end;
    end;

    procedure L_el1(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_el1(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_L_el1(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add(XmlElement.Create('ce'));
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure L_el1x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_el1x(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_L_el1x(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add(XmlElement.Create('ce'));
        E2.Add(XmlElement.Create('ce2'));
        E2.Add('z');
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure L_el2(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_el2(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_L_el2(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add(XmlElement.Create('ce1'));
        E2.Add(XmlElement.Create('ce2'));
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure L_elat(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_elat(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_L_elat(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E3 := XmlElement.Create('ce'); E3.SetAttribute('z', '1'); E3.Add('in'); E2.Add(E3);
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure L_nest(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_nest(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_L_nest(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E3 := XmlElement.Create('ce'); E3.Add(XmlElement.Create('cf')); E3.Add(XmlElement.Create('cg')); E2.Add(E3);
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure L_tx(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_tx(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_L_tx(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add('c');
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure L_cm(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_cm(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_L_cm(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add(XmlComment.Create('cm'));
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure L_cd(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_cd(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_L_cd(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add(XmlCData.Create('cd'));
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure L_pi(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_pi(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_L_pi(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add(XmlProcessingInstruction.Create('pi', 'dd'));
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure L_txt2(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_txt2(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_L_txt2(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add('a');
        E2.Add(XmlComment.Create('cm'));
        E2.Add('b');
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure L_selE(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_selE(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_L_selE(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add(XmlElement.Create('ce'));
        E2.Add(XmlElement.Create('ce'));
        E2.SelectNodes('ce', L1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure L_selEt(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_selEt(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_L_selEt(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add(XmlElement.Create('ce'));
        E2.SelectNodes('ce', L1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure L_selA(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_selA(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_L_selA(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.SetAttribute('k', 'v');
        E2.SelectNodes('@k', L1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure L_selT(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_selT(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_L_selT(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add('c');
        E2.SelectNodes('text()', L1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure L_selNone(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_selNone(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_L_selNone(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add('c');
        E2.SelectNodes('zz', L1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure L_desc(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_desc(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_L_desc(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E3 := XmlElement.Create('ce'); E3.Add('in'); E2.Add(E3);
        L1 := E2.GetDescendantNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure L_empty(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_empty(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_L_empty(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure L_LThenX(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_LThenX(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_L_LThenX(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E2 := XmlElement.Create('p');
        E2.Add(XmlElement.Create('ce'));
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1, 'x');
        end else begin
            P := XmlElement.Create('n', L1, 'x');
            HasP := true;
        end;
    end;

    procedure L_LThenEmpty(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_LThenEmpty(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_L_LThenEmpty(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E2 := XmlElement.Create('p');
        E2.Add(XmlElement.Create('ce'));
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1, '');
        end else begin
            P := XmlElement.Create('n', L1, '');
            HasP := true;
        end;
    end;

    procedure L_EmptyListEmpty(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_EmptyListEmpty(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_L_EmptyListEmpty(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1, '');
        end else begin
            P := XmlElement.Create('n', L1, '');
            HasP := true;
        end;
    end;

    procedure L_EmptyListThenE(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_EmptyListThenE(AsAdd), ',L1,E3,'));
    end;

    [TryFunction]
    local procedure Run_L_EmptyListThenE(AsAdd: Boolean)
    begin
        Reset();
        E3 := XmlElement.Create('e3');
        E2 := XmlElement.Create('p');
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1, E3);
        end else begin
            P := XmlElement.Create('n', L1, E3);
            HasP := true;
        end;
    end;

    procedure L_doc(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_L_doc(AsAdd), ',L1,Doc,'));
    end;

    [TryFunction]
    local procedure Run_L_doc(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Doc := XmlDocument.Create();
        Doc.Add(E1);
        E2 := XmlElement.Create('p');
        E2.Add(XmlElement.Create('ce'));
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure X_NMN__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NMN__(AsAdd), ',,'));
    end;

    [TryFunction]
    local procedure Run_X_NMN__(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        N1 := M1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1);
        end else begin
            P := XmlElement.Create('n', N1);
            HasP := true;
        end;
    end;

    procedure X_NMN_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NMN_x(AsAdd), ',,'));
    end;

    [TryFunction]
    local procedure Run_X_NMN_x(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        N1 := M1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, 'x');
        end else begin
            P := XmlElement.Create('n', N1, 'x');
            HasP := true;
        end;
    end;

    procedure X_NMA__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NMA__(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_X_NMA__(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        Q.Add(M1);
        N1 := M1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1);
        end else begin
            P := XmlElement.Create('n', N1);
            HasP := true;
        end;
    end;

    procedure X_NMA_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NMA_x(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_X_NMA_x(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        Q.Add(M1);
        N1 := M1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, 'x');
        end else begin
            P := XmlElement.Create('n', N1, 'x');
            HasP := true;
        end;
    end;

    procedure X_NMR__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NMR__(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_X_NMR__(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        Q.Add(M1);
        M1.Remove();
        N1 := M1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1);
        end else begin
            P := XmlElement.Create('n', N1);
            HasP := true;
        end;
    end;

    procedure X_NMR_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NMR_x(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_X_NMR_x(AsAdd: Boolean)
    begin
        Reset();
        M1 := XmlComment.Create('m1');
        Q.Add(M1);
        M1.Remove();
        N1 := M1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, 'x');
        end else begin
            P := XmlElement.Create('n', N1, 'x');
            HasP := true;
        end;
    end;

    procedure X_NDN__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NDN__(AsAdd), ',,'));
    end;

    [TryFunction]
    local procedure Run_X_NDN__(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        N1 := D1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1);
        end else begin
            P := XmlElement.Create('n', N1);
            HasP := true;
        end;
    end;

    procedure X_NDN_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NDN_x(AsAdd), ',,'));
    end;

    [TryFunction]
    local procedure Run_X_NDN_x(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        N1 := D1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, 'x');
        end else begin
            P := XmlElement.Create('n', N1, 'x');
            HasP := true;
        end;
    end;

    procedure X_NDA__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NDA__(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_X_NDA__(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        Q.Add(D1);
        N1 := D1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1);
        end else begin
            P := XmlElement.Create('n', N1);
            HasP := true;
        end;
    end;

    procedure X_NDA_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NDA_x(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_X_NDA_x(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        Q.Add(D1);
        N1 := D1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, 'x');
        end else begin
            P := XmlElement.Create('n', N1, 'x');
            HasP := true;
        end;
    end;

    procedure X_NDR__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NDR__(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_X_NDR__(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        Q.Add(D1);
        D1.Remove();
        N1 := D1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1);
        end else begin
            P := XmlElement.Create('n', N1);
            HasP := true;
        end;
    end;

    procedure X_NDR_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NDR_x(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_X_NDR_x(AsAdd: Boolean)
    begin
        Reset();
        D1 := XmlCData.Create('d1');
        Q.Add(D1);
        D1.Remove();
        N1 := D1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, 'x');
        end else begin
            P := XmlElement.Create('n', N1, 'x');
            HasP := true;
        end;
    end;

    procedure X_NIN__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NIN__(AsAdd), ',,'));
    end;

    [TryFunction]
    local procedure Run_X_NIN__(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        N1 := I1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1);
        end else begin
            P := XmlElement.Create('n', N1);
            HasP := true;
        end;
    end;

    procedure X_NIN_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NIN_x(AsAdd), ',,'));
    end;

    [TryFunction]
    local procedure Run_X_NIN_x(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        N1 := I1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, 'x');
        end else begin
            P := XmlElement.Create('n', N1, 'x');
            HasP := true;
        end;
    end;

    procedure X_NIA__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NIA__(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_X_NIA__(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        Q.Add(I1);
        N1 := I1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1);
        end else begin
            P := XmlElement.Create('n', N1);
            HasP := true;
        end;
    end;

    procedure X_NIA_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NIA_x(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_X_NIA_x(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        Q.Add(I1);
        N1 := I1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, 'x');
        end else begin
            P := XmlElement.Create('n', N1, 'x');
            HasP := true;
        end;
    end;

    procedure X_NIR__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NIR__(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_X_NIR__(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        Q.Add(I1);
        I1.Remove();
        N1 := I1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1);
        end else begin
            P := XmlElement.Create('n', N1);
            HasP := true;
        end;
    end;

    procedure X_NIR_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NIR_x(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_X_NIR_x(AsAdd: Boolean)
    begin
        Reset();
        I1 := XmlProcessingInstruction.Create('i1', 'dd');
        Q.Add(I1);
        I1.Remove();
        N1 := I1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, 'x');
        end else begin
            P := XmlElement.Create('n', N1, 'x');
            HasP := true;
        end;
    end;

    procedure X_NAN__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NAN__(AsAdd), ',,'));
    end;

    [TryFunction]
    local procedure Run_X_NAN__(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        N1 := A1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1);
        end else begin
            P := XmlElement.Create('n', N1);
            HasP := true;
        end;
    end;

    procedure X_NAN_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NAN_x(AsAdd), ',,'));
    end;

    [TryFunction]
    local procedure Run_X_NAN_x(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        N1 := A1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, 'x');
        end else begin
            P := XmlElement.Create('n', N1, 'x');
            HasP := true;
        end;
    end;

    procedure X_NAA__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NAA__(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_X_NAA__(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        Q.Add(A1);
        N1 := A1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1);
        end else begin
            P := XmlElement.Create('n', N1);
            HasP := true;
        end;
    end;

    procedure X_NAA_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NAA_x(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_X_NAA_x(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        Q.Add(A1);
        N1 := A1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, 'x');
        end else begin
            P := XmlElement.Create('n', N1, 'x');
            HasP := true;
        end;
    end;

    procedure X_NAR__(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NAR__(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_X_NAR__(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        Q.Add(A1);
        A1.Remove();
        N1 := A1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1);
        end else begin
            P := XmlElement.Create('n', N1);
            HasP := true;
        end;
    end;

    procedure X_NAR_x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_NAR_x(AsAdd), ',Q,'));
    end;

    [TryFunction]
    local procedure Run_X_NAR_x(AsAdd: Boolean)
    begin
        Reset();
        A1 := XmlAttribute.Create('a1', 'v');
        Q.Add(A1);
        A1.Remove();
        N1 := A1.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(N1, 'x');
        end else begin
            P := XmlElement.Create('n', N1, 'x');
            HasP := true;
        end;
    end;

    procedure X_3NMN(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NMN(AsAdd), ',E1,'));
    end;

    [TryFunction]
    local procedure Run_X_3NMN(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        M2 := XmlComment.Create('m2');
        N1 := M2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, N1);
        end else begin
            P := XmlElement.Create('n', E1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NMNt(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NMNt(AsAdd), ',T1,'));
    end;

    [TryFunction]
    local procedure Run_X_3NMNt(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        M2 := XmlComment.Create('m2');
        N1 := M2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, N1);
        end else begin
            P := XmlElement.Create('n', T1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NMA(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NMA(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_X_3NMA(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        M2 := XmlComment.Create('m2');
        Q.Add(M2);
        N1 := M2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, N1);
        end else begin
            P := XmlElement.Create('n', E1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NMAt(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NMAt(AsAdd), ',T1,Q,'));
    end;

    [TryFunction]
    local procedure Run_X_3NMAt(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        M2 := XmlComment.Create('m2');
        Q.Add(M2);
        N1 := M2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, N1);
        end else begin
            P := XmlElement.Create('n', T1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NDN(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NDN(AsAdd), ',E1,'));
    end;

    [TryFunction]
    local procedure Run_X_3NDN(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        D2 := XmlCData.Create('d2');
        N1 := D2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, N1);
        end else begin
            P := XmlElement.Create('n', E1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NDNt(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NDNt(AsAdd), ',T1,'));
    end;

    [TryFunction]
    local procedure Run_X_3NDNt(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        D2 := XmlCData.Create('d2');
        N1 := D2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, N1);
        end else begin
            P := XmlElement.Create('n', T1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NDA(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NDA(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_X_3NDA(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        D2 := XmlCData.Create('d2');
        Q.Add(D2);
        N1 := D2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, N1);
        end else begin
            P := XmlElement.Create('n', E1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NDAt(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NDAt(AsAdd), ',T1,Q,'));
    end;

    [TryFunction]
    local procedure Run_X_3NDAt(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        D2 := XmlCData.Create('d2');
        Q.Add(D2);
        N1 := D2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, N1);
        end else begin
            P := XmlElement.Create('n', T1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NIN(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NIN(AsAdd), ',E1,'));
    end;

    [TryFunction]
    local procedure Run_X_3NIN(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        I2 := XmlProcessingInstruction.Create('i2', 'dd');
        N1 := I2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, N1);
        end else begin
            P := XmlElement.Create('n', E1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NINt(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NINt(AsAdd), ',T1,'));
    end;

    [TryFunction]
    local procedure Run_X_3NINt(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        I2 := XmlProcessingInstruction.Create('i2', 'dd');
        N1 := I2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, N1);
        end else begin
            P := XmlElement.Create('n', T1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NIA(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NIA(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_X_3NIA(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        I2 := XmlProcessingInstruction.Create('i2', 'dd');
        Q.Add(I2);
        N1 := I2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, N1);
        end else begin
            P := XmlElement.Create('n', E1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NIAt(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NIAt(AsAdd), ',T1,Q,'));
    end;

    [TryFunction]
    local procedure Run_X_3NIAt(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        I2 := XmlProcessingInstruction.Create('i2', 'dd');
        Q.Add(I2);
        N1 := I2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, N1);
        end else begin
            P := XmlElement.Create('n', T1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NAN(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NAN(AsAdd), ',E1,'));
    end;

    [TryFunction]
    local procedure Run_X_3NAN(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        A2 := XmlAttribute.Create('a2', 'v');
        N1 := A2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, N1);
        end else begin
            P := XmlElement.Create('n', E1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NANt(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NANt(AsAdd), ',T1,'));
    end;

    [TryFunction]
    local procedure Run_X_3NANt(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        A2 := XmlAttribute.Create('a2', 'v');
        N1 := A2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, N1);
        end else begin
            P := XmlElement.Create('n', T1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NAA(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NAA(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_X_3NAA(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        A2 := XmlAttribute.Create('a2', 'v');
        Q.Add(A2);
        N1 := A2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, N1);
        end else begin
            P := XmlElement.Create('n', E1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NAAt(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NAAt(AsAdd), ',T1,Q,'));
    end;

    [TryFunction]
    local procedure Run_X_3NAAt(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        A2 := XmlAttribute.Create('a2', 'v');
        Q.Add(A2);
        N1 := A2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, N1);
        end else begin
            P := XmlElement.Create('n', T1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NTN(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NTN(AsAdd), ',E1,'));
    end;

    [TryFunction]
    local procedure Run_X_3NTN(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        T2 := XmlText.Create('t2');
        N1 := T2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, N1);
        end else begin
            P := XmlElement.Create('n', E1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NTNt(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NTNt(AsAdd), ',T1,'));
    end;

    [TryFunction]
    local procedure Run_X_3NTNt(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        T2 := XmlText.Create('t2');
        N1 := T2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, N1);
        end else begin
            P := XmlElement.Create('n', T1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NTA(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NTA(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_X_3NTA(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        T2 := XmlText.Create('t2');
        Q.Add(T2);
        N1 := T2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, N1);
        end else begin
            P := XmlElement.Create('n', E1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NTAt(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NTAt(AsAdd), ',T1,Q,'));
    end;

    [TryFunction]
    local procedure Run_X_3NTAt(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        T2 := XmlText.Create('t2');
        Q.Add(T2);
        N1 := T2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, N1);
        end else begin
            P := XmlElement.Create('n', T1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NEN(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NEN(AsAdd), ',E1,'));
    end;

    [TryFunction]
    local procedure Run_X_3NEN(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E2 := XmlElement.Create('e2');
        N1 := E2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, N1);
        end else begin
            P := XmlElement.Create('n', E1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NENt(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NENt(AsAdd), ',T1,'));
    end;

    [TryFunction]
    local procedure Run_X_3NENt(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        E2 := XmlElement.Create('e2');
        N1 := E2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, N1);
        end else begin
            P := XmlElement.Create('n', T1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NEA(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NEA(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_X_3NEA(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        N1 := E2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, N1);
        end else begin
            P := XmlElement.Create('n', E1, N1);
            HasP := true;
        end;
    end;

    procedure X_3NEAt(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_3NEAt(AsAdd), ',T1,Q,'));
    end;

    [TryFunction]
    local procedure Run_X_3NEAt(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('t1');
        E2 := XmlElement.Create('e2');
        Q.Add(E2);
        N1 := E2.AsXmlNode();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, N1);
        end else begin
            P := XmlElement.Create('n', T1, N1);
            HasP := true;
        end;
    end;

    procedure X_EKN(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_EKN(AsAdd), ',E1,'));
    end;

    [TryFunction]
    local procedure Run_X_EKN(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E1.Add('c');
        E1.Add(XmlElement.Create('ce'));
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1);
        end else begin
            P := XmlElement.Create('n', E1);
            HasP := true;
        end;
    end;

    procedure X_EKN_same(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_EKN_same(AsAdd), ',E1,'));
    end;

    [TryFunction]
    local procedure Run_X_EKN_same(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E1.Add('c');
        E1.Add(XmlElement.Create('ce'));
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E1);
        end else begin
            P := XmlElement.Create('n', E1, E1);
            HasP := true;
        end;
    end;

    procedure X_EKA(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_EKA(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_X_EKA(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E1.Add('c');
        E1.Add(XmlElement.Create('ce'));
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1);
        end else begin
            P := XmlElement.Create('n', E1);
            HasP := true;
        end;
    end;

    procedure X_EKA_same(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_EKA_same(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_X_EKA_same(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E1.Add('c');
        E1.Add(XmlElement.Create('ce'));
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E1);
        end else begin
            P := XmlElement.Create('n', E1, E1);
            HasP := true;
        end;
    end;

    procedure X_EKR(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_EKR(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_X_EKR(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E1.Remove();
        E1.Add('c');
        E1.Add(XmlElement.Create('ce'));
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1);
        end else begin
            P := XmlElement.Create('n', E1);
            HasP := true;
        end;
    end;

    procedure X_EKR_same(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_EKR_same(AsAdd), ',E1,Q,'));
    end;

    [TryFunction]
    local procedure Run_X_EKR_same(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Q.Add(E1);
        E1.Remove();
        E1.Add('c');
        E1.Add(XmlElement.Create('ce'));
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E1);
        end else begin
            P := XmlElement.Create('n', E1, E1);
            HasP := true;
        end;
    end;

    procedure X_EKD(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_EKD(AsAdd), ',E1,Doc,'));
    end;

    [TryFunction]
    local procedure Run_X_EKD(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Doc := XmlDocument.Create();
        Doc.Add(E1);
        E1.Add('c');
        E1.Add(XmlElement.Create('ce'));
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1);
        end else begin
            P := XmlElement.Create('n', E1);
            HasP := true;
        end;
    end;

    procedure X_EKD_same(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_EKD_same(AsAdd), ',E1,Doc,'));
    end;

    [TryFunction]
    local procedure Run_X_EKD_same(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        Doc := XmlDocument.Create();
        Doc.Add(E1);
        E1.Add('c');
        E1.Add(XmlElement.Create('ce'));
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, E1);
        end else begin
            P := XmlElement.Create('n', E1, E1);
            HasP := true;
        end;
    end;

    procedure X_T0(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_T0(AsAdd), ',T1,'));
    end;

    [TryFunction]
    local procedure Run_X_T0(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1);
        end else begin
            P := XmlElement.Create('n', T1);
            HasP := true;
        end;
    end;

    procedure X_T0e(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_T0e(AsAdd), ',T1,'));
    end;

    [TryFunction]
    local procedure Run_X_T0e(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, '');
        end else begin
            P := XmlElement.Create('n', T1, '');
            HasP := true;
        end;
    end;

    procedure X_T0x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_T0x(AsAdd), ',T1,'));
    end;

    [TryFunction]
    local procedure Run_X_T0x(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, 'x');
        end else begin
            P := XmlElement.Create('n', T1, 'x');
            HasP := true;
        end;
    end;

    procedure X_ET0(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_ET0(AsAdd), ',E1,T1,'));
    end;

    [TryFunction]
    local procedure Run_X_ET0(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        T1 := XmlText.Create('');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, T1);
        end else begin
            P := XmlElement.Create('n', E1, T1);
            HasP := true;
        end;
    end;

    procedure X_T0T(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_T0T(AsAdd), ',T1,T2,'));
    end;

    [TryFunction]
    local procedure Run_X_T0T(AsAdd: Boolean)
    begin
        Reset();
        T1 := XmlText.Create('');
        T2 := XmlText.Create('t2');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(T1, T2);
        end else begin
            P := XmlElement.Create('n', T1, T2);
            HasP := true;
        end;
    end;

    procedure X_ET0x(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_ET0x(AsAdd), ',E1,T1,'));
    end;

    [TryFunction]
    local procedure Run_X_ET0x(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        T1 := XmlText.Create('');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, T1, 'x');
        end else begin
            P := XmlElement.Create('n', E1, T1, 'x');
            HasP := true;
        end;
    end;

    procedure X_Ens(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_Ens(AsAdd), ',E1,'));
    end;

    [TryFunction]
    local procedure Run_X_Ens(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1', 'urn:x');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1);
        end else begin
            P := XmlElement.Create('n', E1);
            HasP := true;
        end;
    end;

    procedure X_Ens2(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_Ens2(AsAdd), ',E1,T2,'));
    end;

    [TryFunction]
    local procedure Run_X_Ens2(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1', 'urn:x');
        T2 := XmlText.Create('t2');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, T2);
        end else begin
            P := XmlElement.Create('n', E1, T2);
            HasP := true;
        end;
    end;

    procedure X_Eat(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_X_Eat(AsAdd), ',E1,'));
    end;

    [TryFunction]
    local procedure Run_X_Eat(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E1.SetAttribute('z', '1');
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, 'x');
        end else begin
            P := XmlElement.Create('n', E1, 'x');
            HasP := true;
        end;
    end;

    procedure Y_Lce(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_Y_Lce(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_Y_Lce(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add('c');
        E2.Add(XmlElement.Create('ce'));
        L1 := E2.GetChildElements();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure Y_Llive(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_Y_Llive(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_Y_Llive(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add('c');
        L1 := E2.GetChildNodes();
        E2.Add(XmlElement.Create('late'));
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure Y_Lrem(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_Y_Lrem(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_Y_Lrem(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add('c');
        L1 := E2.GetChildNodes();
        E2.RemoveNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure Y_LdescE(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_Y_LdescE(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_Y_LdescE(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add(XmlElement.Create('ce'));
        L1 := E2.GetDescendantElements();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure Y_LNsX(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_Y_LNsX(AsAdd), ',E1,L1,'));
    end;

    [TryFunction]
    local procedure Run_Y_LNsX(AsAdd: Boolean)
    begin
        Reset();
        E1 := XmlElement.Create('e1');
        E2 := XmlElement.Create('p');
        E2.Add(XmlElement.Create('ce'));
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(E1, 'urn:x', L1);
        end else begin
            P := XmlElement.Create('n', E1, 'urn:x', L1);
            HasP := true;
        end;
    end;

    procedure Y_LescT(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_Y_LescT(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_Y_LescT(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add('a<b&c>d');
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure Y_LescE(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_Y_LescE(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_Y_LescE(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E3 := XmlElement.Create('ce'); E3.SetAttribute('z', 'x"y&<>''q'); E3.Add('a<b&'); E2.Add(E3);
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure Y_LescD(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_Y_LescD(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_Y_LescD(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add(XmlCData.Create('a<b&]]'));
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure Y_LescC(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_Y_LescC(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_Y_LescC(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add(XmlComment.Create('a<b&'));
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure Y_LescA(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_Y_LescA(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_Y_LescA(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.SetAttribute('k', 'a"b&<>');
        E2.SelectNodes('@k', L1);
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure Y_LescNs(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_Y_LescNs(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_Y_LescNs(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E3 := XmlElement.Create('ce', 'urn:x'); E2.Add(E3);
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure Y_LescPre(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_Y_LescPre(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_Y_LescPre(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E3 := XmlElement.Create('ce', 'urn:x'); E3.Add(XmlElement.Create('cf', 'urn:y')); E2.Add(E3);
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure Y_LescNL(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_Y_LescNL(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_Y_LescNL(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add('a');
        E2.Add(XmlText.Create(''));
        E2.Add(XmlElement.Create('e'));
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

    procedure Y_LescEmptyT(AsAdd: Boolean): Text
    begin
        exit(Finish(Run_Y_LescEmptyT(AsAdd), ',L1,'));
    end;

    [TryFunction]
    local procedure Run_Y_LescEmptyT(AsAdd: Boolean)
    begin
        Reset();
        E2 := XmlElement.Create('p');
        E2.Add(XmlText.Create(''));
        L1 := E2.GetChildNodes();
        if AsAdd then begin
            P := XmlElement.Create('n');
            HasP := true;
            P.Add(L1);
        end else begin
            P := XmlElement.Create('n', L1);
            HasP := true;
        end;
    end;

}
