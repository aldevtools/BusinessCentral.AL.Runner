// The helpers of corpus master corpus:"LT FM Option" (corpus PRs 1249, 1250, 1256), for fm_format_matrix.rs.
    [TryFunction]
    local procedure TryN(V: Option " ",Draft,Active; N: Integer; var R: Text)
    begin
        R := Format(V, 0, N);
    end;

    [TryFunction]
    local procedure TryS(V: Option " ",Draft,Active; S: Text; var R: Text)
    begin
        R := Format(V, 0, S);
    end;
