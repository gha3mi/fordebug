module fordebug

   use, intrinsic :: iso_fortran_env, only: int32, int64, real32, real64
   use fortime, only: timer

   implicit none

   private

   public pwrite, timer, ptimer_start, ptimer_stop, debug, debug_loc

#if defined(FOR_DEBUG)
   logical, parameter, private :: DEBUG_MODE = .true.
#else
   logical, parameter, private :: DEBUG_MODE = .false.
#endif

   integer, parameter, public :: debug_none    = 0
   integer, parameter, public :: debug_error   = 1
   integer, parameter, public :: debug_warning = 2
   integer, parameter, public :: debug_info    = 3

   integer, parameter, private :: MAX_LENGTH_CATEGORY   = 32
   integer, parameter, private :: MAX_LENGTH_MESSAGE    = 128
   integer, parameter, private :: MAX_LENGTH_LOCATION   = 128
   integer, parameter, private :: MAX_LENGTH_SUGGESTION = 128

   !===============================================================================
   type debug
      logical, private :: dbg = DEBUG_MODE                  !! debug mode flag
      logical :: ok = .true.                                  !! .true. means no error/warning/info
      integer, private :: code = 0
      integer, private :: severity = debug_none
      character(MAX_LENGTH_CATEGORY), private :: category = ""
      character(MAX_LENGTH_LOCATION), private :: location = ""
      character(MAX_LENGTH_MESSAGE), private :: message = ""
      character(MAX_LENGTH_SUGGESTION), private :: suggestion = ""
   contains
      procedure :: set
      procedure :: get_code
      procedure :: get_severity
      procedure :: get_category
      procedure :: get_message
      procedure :: get_location
      procedure :: get_suggestion
      procedure :: has_error
      procedure :: has_warning
      procedure :: has_info
      procedure :: format => format_diagnostic
      procedure :: print => print_error
      procedure :: reset
   end type debug
   !===============================================================================

   interface
      !===============================================================================
      !> author: Seyed Ali Ghasemi
#if !defined(NOPURE_DEBUG)
      pure module subroutine pwrite(&
#else
      impure module subroutine pwrite(&
#endif
         message, format, file, &
         R0i32, R0r32, R0c32, R0i64, R0r64, R0c64, R0ch, &
         R1i32, R1r32, R1c32, R1i64, R1r64, R1c64, &
         R2i32, R2r32, R2c32, R2i64, R2r64, R2c64, &
         access)
         implicit none
         character(*),     intent(in), optional :: message    !! Message to print
         character(*),     intent(in), optional :: file       !! File to write to
         character(*),     intent(in), optional :: format     !! Format to use for printing

         character(*),     intent(in), optional :: R0ch       !! Rank=0, character

         integer(int32),   intent(in), optional :: R0i32      !! Rank=0, integer, kind=int32
         integer(int64),   intent(in), optional :: R0i64      !! Rank=0, integer, kind=int64
         real(real32),     intent(in), optional :: R0r32      !! Rank=0, real   , kind=real32
         real(real64),     intent(in), optional :: R0r64      !! Rank=0, real   , kind=real64
         complex(real32),  intent(in), optional :: R0c32      !! Rank=0, complex, kind=real32
         complex(real64),  intent(in), optional :: R0c64      !! Rank=0, complex, kind=real64

         integer(int32),   intent(in), optional :: R1i32(:)   !! Rank=1, integer, kind=int32
         integer(int64),   intent(in), optional :: R1i64(:)   !! Rank=1, integer, kind=int64
         real(real32),     intent(in), optional :: R1r32(:)   !! Rank=1, real   , kind=real32
         real(real64),     intent(in), optional :: R1r64(:)   !! Rank=1, real   , kind=real64
         complex(real32),  intent(in), optional :: R1c32(:)   !! Rank=1, complex, kind=real32
         complex(real64),  intent(in), optional :: R1c64(:)   !! Rank=1, complex, kind=real64

         integer(int32),   intent(in), optional :: R2i32(:,:) !! Rank=2, integer, kind=int32
         integer(int64),   intent(in), optional :: R2i64(:,:) !! Rank=2, integer, kind=int64
         real(real32),     intent(in), optional :: R2r32(:,:) !! Rank=2, real   , kind=real32
         real(real64),     intent(in), optional :: R2r64(:,:) !! Rank=2, real   , kind=real64
         complex(real32),  intent(in), optional :: R2c32(:,:) !! Rank=2, complex, kind=real32
         complex(real64),  intent(in), optional :: R2c64(:,:) !! Rank=2, complex, kind=real64

         character(*),     intent(in), optional :: access     !! Access mode for file
      end subroutine pwrite
      !===============================================================================


      !===============================================================================
      !> author: Seyed Ali Ghasemi
#if !defined(NOPURE_DEBUG)
      pure module subroutine ptimer_start(t)
#else
      impure module subroutine ptimer_start(t)
#endif
         implicit none
         type(timer), intent(inout) :: t
      end subroutine ptimer_start
      !===============================================================================


      !===============================================================================
      !> author: Seyed Ali Ghasemi
#if !defined(NOPURE_DEBUG)
      pure module subroutine ptimer_stop(t, message)
#else
      impure module subroutine ptimer_stop(t, message)
#endif
         implicit none
         type(timer), intent(inout) :: t
         character(len=*), intent(in), optional :: message
      end subroutine ptimer_stop
      !===============================================================================
   end interface

contains

   !===============================================================================
   !> author: Seyed Ali Ghasemi
   !> license: BSD 3-Clause
   pure elemental subroutine set(this, severity, code, category, message, location, suggestion)
      class(debug), intent(inout) :: this
      integer, intent(in) :: severity
      integer, intent(in) :: code
      character(len=*), intent(in) :: category
      character(len=*), intent(in) :: message
      character(len=*), intent(in) :: location
      character(len=*), intent(in) :: suggestion

      if (.not. this%dbg) return
      if (severity < debug_none .or. severity > debug_info) error stop "Invalid severity level"
      if (severity == debug_none .and. code == 0) then
         call this%reset()
         return
      end if
      this%ok         = .false.
      this%severity   = severity
      this%code       = code
      this%category   = category
      this%message    = message
      this%suggestion = suggestion
      this%location   = location
   end subroutine set
   !===============================================================================

   !> The application-defined diagnostic code, or zero after reset.
   pure elemental integer function get_code(this)
      class(debug), intent(in) :: this
      get_code = this%code
   end function get_code

   !> One of debug_none, debug_error, debug_warning or debug_info.
   pure elemental integer function get_severity(this)
      class(debug), intent(in) :: this
      get_severity = this%severity
   end function get_severity

   pure elemental character(MAX_LENGTH_CATEGORY) function get_category(this)
      class(debug), intent(in) :: this
      get_category = this%category
   end function get_category

   pure elemental character(MAX_LENGTH_MESSAGE) function get_message(this)
      class(debug), intent(in) :: this
      get_message = this%message
   end function get_message

   pure elemental character(MAX_LENGTH_LOCATION) function get_location(this)
      class(debug), intent(in) :: this
      get_location = this%location
   end function get_location

   pure elemental character(MAX_LENGTH_SUGGESTION) function get_suggestion(this)
      class(debug), intent(in) :: this
      get_suggestion = this%suggestion
   end function get_suggestion

   pure elemental logical function has_error(this)
      class(debug), intent(in) :: this
      has_error = this%severity == debug_error
   end function has_error

   pure elemental logical function has_warning(this)
      class(debug), intent(in) :: this
      has_warning = this%severity == debug_warning
   end function has_warning

   pure elemental logical function has_info(this)
      class(debug), intent(in) :: this
      has_info = this%severity == debug_info
   end function has_info


   !===============================================================================
   !> author: Seyed Ali Ghasemi
   !> license: BSD 3-Clause
   pure function debug_loc(file, line) result(s)
      character(*), intent(in) :: file
      integer,      intent(in) :: line
      character(len=256) :: s
      write(s,"(a,':',i0)") trim(file), line
   end function debug_loc
   !===============================================================================


   !===============================================================================
   !> author: Seyed Ali Ghasemi
   !> license: BSD 3-Clause
   !> Return plain text by default, or an empty string when there is no diagnostic.
   pure function format_diagnostic(this, color) result(line)
      class(debug), intent(in) :: this
      logical, intent(in), optional :: color !! Include ANSI terminal colors when true.
      character(:), allocatable :: line
      character(len=1) :: sev_letter
      character(len=*), parameter :: &
         ESC   = char(27), &
         RED   = ESC//"[31m", &
         YEL   = ESC//"[33m", &
         BLU   = ESC//"[34m", &
         GRY   = ESC//"[90m", &
         RST   = ESC//"[0m"
      character(len=5)  :: prefix, gray
      character(len=4)  :: clear
      character(len=20) :: code_str
      logical :: colored

      if (.not. this%dbg .or. this%ok) then
         line = ""
         return
      end if
      select case (this%severity)
       case (debug_error);   sev_letter = "E"; prefix = RED
       case (debug_warning); sev_letter = "W"; prefix = YEL
       case (debug_info);    sev_letter = "I"; prefix = BLU
       case default;         sev_letter = "N"; prefix = GRY
      end select

      colored = .false.
      if (present(color)) colored = color
      gray = GRY
      clear = RST
      if (.not. colored) then
         prefix = ""
         gray = ""
         clear = ""
      end if

      write(code_str,"(i0)") this%code
      line = trim(prefix)//"["//sev_letter//trim(code_str)//"]"//trim(clear)
      if (len_trim(this%location) > 0) then
         line = line//" ("//trim(gray)//trim(this%location)//trim(clear)//")"
      end if
      if (len_trim(this%category) > 0) line = line//" "//trim(this%category)//":"
      if (len_trim(this%message) > 0) line = line//" "//trim(this%message)
      if (len_trim(this%suggestion) > 0) line = line//" ["//trim(this%suggestion)//"]"
   end function format_diagnostic

   !> Print a colored diagnostic to standard output.
   impure subroutine print_error(this)
      class(debug), intent(in) :: this
      character(:), allocatable :: line

      if (.not. this%dbg .or. this%ok) return
      line = this%format(color=.true.)
      write(*,"(a)") line
   end subroutine print_error
   !===============================================================================


   !===============================================================================
   !> author: Seyed Ali Ghasemi
   !> license: BSD 3-Clause
   pure elemental subroutine reset(this)
      class(debug), intent(inout) :: this

      this%dbg        = DEBUG_MODE
      this%ok         = .true.
      this%code       = 0
      this%severity   = debug_none
      this%category   = ""
      this%message    = ""
      this%location   = ""
      this%suggestion = ""
   end subroutine reset
   !===============================================================================

end module fordebug
