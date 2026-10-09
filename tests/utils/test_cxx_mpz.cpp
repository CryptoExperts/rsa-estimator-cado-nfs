#include "cado.h" // IWYU pragma: keep

#include <cstdint>

#include <limits>
#include <string>
#include <type_traits>

#include <gmp.h>
#include "fmt/base.h"
#include "fmt/format.h"

#include "cxx_mpz.hpp"
#include "gmp_auxx.hpp"
#include "macros.h"

/* we've had this cxx_mpz type around for years, and yet no proper
 * unit testing is in place. At the very least, the specifics of fmt
 * printing deserve their own test.
 */

static void check(long z, fmt::format_string<cxx_mpz> const & format, std::string const & fcopy, std::string const & exp)
{
    cxx_mpz zz = z;
    std::string gotz = fmt::format(fmt::runtime(format), z);
    std::string gotzz = fmt::format(fmt::runtime(format), zz);
    if (gotz == exp && gotzz == exp)
        return;
    throw cado::error("format error while printing {} with format {}:"
            " long -> {} ; cxx_mpz -> {} ; expected {}",
            z, fcopy, gotz, gotzz, exp);
}

#define checkcheck(a,b,c) check(a,b,b,c)

/* integral on the left of a binary operator with a cxx_mpz. We compare
 * with what we get after converting the integral to cxx_mpz first.
 */
template<typename T>
static void check_left_operand(T a, long b)
{
    const cxx_mpz za = a;
    const cxx_mpz zb = b;
    ASSERT_ALWAYS(a + zb == za + zb);
    ASSERT_ALWAYS(a - zb == za - zb);
    ASSERT_ALWAYS(a * zb == za * zb);
    if (b) {
        ASSERT_ALWAYS(a / zb == za / zb);
        ASSERT_ALWAYS(a % zb == za % zb);
    }
    cxx_mpz r = zb;
    gmp_auxx::mpz_sub(r, a, r);
    ASSERT_ALWAYS(r == za - zb);
}

template<typename T>
static void check_left_operand()
{
    for(long const b : { 0L, 1L, -1L, 17L, -17L,
            std::numeric_limits<long>::max(),
            std::numeric_limits<long>::min() }) {
        check_left_operand<T>(0, b);
        check_left_operand<T>(5, b);
        check_left_operand<T>(std::numeric_limits<T>::max(), b);
        check_left_operand<T>(std::numeric_limits<T>::min(), b);
        if constexpr (std::is_signed_v<T>)
            check_left_operand<T>(-5, b);
    }
}

int main()
{
    {
        const long z = 1234;
        checkcheck(z, "{}", "1234");
        checkcheck(z, "{:x}", "4d2");
        checkcheck(z, "{:#x}", "0x4d2");
        checkcheck(z, "{:X}", "4D2");
        checkcheck(z, "{:#X}", "0X4D2");
        checkcheck(-z, "{:#X}", "-0X4D2");
        checkcheck(-z, "{:#o}", "-02322");
    }
    check_left_operand<int>();
    check_left_operand<long>();
    check_left_operand<long long>();
    check_left_operand<int64_t>();
    check_left_operand<unsigned int>();
    check_left_operand<unsigned long>();
    check_left_operand<uint64_t>();
}
