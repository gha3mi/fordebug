program test_diagnostics
   use fordebug, only: debug, debug_none, debug_error, debug_warning, debug_info
   implicit none

   type(debug) :: err

   if (any([debug_none, debug_error, debug_warning, debug_info] /= [0, 1, 2, 3])) error stop "severity constants"
   call check_empty(err)
   call err%set(debug_error, 100, "math", "Division by zero", "solve", "Check the denominator.")
#ifdef FOR_DEBUG
   call check_error(err)
   call err%set(debug_warning, 0, "", "Loss of precision", "", "")
   if (err%ok .or. .not. err%has_warning() .or. err%has_error() .or. err%has_info()) error stop "warning"
   if (err%format() /= "[W0] Loss of precision") error stop "empty fields"

   call err%set(debug_info, 12, "solver", "Converged", "", "")
   if (err%ok .or. .not. err%has_info() .or. err%has_error() .or. err%has_warning()) error stop "info"
   if (err%format() /= "[I12] solver: Converged") error stop "info text"

   call err%set(debug_none, 0, "", "", "", "")
   call check_empty(err)
   call err%set(1, 42, "input", "Invalid value", "", "")
   if (.not. err%has_error()) error stop "numeric severity"
#else
   call check_empty(err)
#endif
   call err%reset()
   call check_empty(err)

contains

   pure subroutine check_empty(item)
      type(debug), intent(in) :: item

      if (.not. item%ok .or. item%get_code() /= 0 .or. item%get_severity() /= debug_none) error stop "empty state"
      if (item%has_error() .or. item%has_warning() .or. item%has_info()) error stop "empty severity"
      if (item%get_message() /= "" .or. item%get_category() /= "") error stop "empty message"
      if (item%get_location() /= "" .or. item%get_suggestion() /= "") error stop "empty details"
      if (len(item%format()) /= 0) error stop "empty text"
   end subroutine check_empty

#ifdef FOR_DEBUG
   pure subroutine check_error(item)
      type(debug), intent(in) :: item
      character(:), allocatable :: text

      if (item%ok .or. .not. item%has_error() .or. item%has_warning() .or. item%has_info()) error stop "error"
      if (item%get_code() /= 100 .or. item%get_severity() /= debug_error) error stop "code and severity"
      if (item%get_category() /= "math" .or. item%get_location() /= "solve") error stop "category and location"
      if (item%get_message() /= "Division by zero") error stop "message"
      if (item%get_suggestion() /= "Check the denominator.") error stop "suggestion"
      text = item%format()
      if (text /= "[E100] (solve) math: Division by zero [Check the denominator.]") error stop "plain text"
      if (index(item%format(color=.true.), achar(27)//"[31m[E100]") /= 1) error stop "terminal color"
      if (item%format() /= text) error stop "format changed the diagnostic"
   end subroutine check_error
#endif
end program test_diagnostics
