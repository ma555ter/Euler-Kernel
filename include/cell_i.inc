%ifndef CELL_I_INC
%define CELL_I_INC

%define PHASE_MASK      3
%define DIR_UNPACK      0
%define DIR_ARCHIVE     1
%define ENTROPY_FWD     0
%define ENTROPY_BWD     1

struc cell_i_t
    .phase:             resd 1  ; +0
    .mod_4:             resd 1  ; +4
    .direction:         resd 1  ; +8
    .entropy_arrow:     resd 1  ; +12
    .next_unpack:       resd 1  ; +16
    .next_archive:      resd 1  ; +20
    .turns_to_close:    resd 1  ; +24
    .closed:            resd 1  ; +28
endstruc

%endif
