#include "cado.h" // IWYU pragma: keep

#include <cctype>

#include <istream>
#include <limits>
#include <ostream>
#include <utility>

#include "fmt/base.h"

#include "cofactoring_strategy.hpp"
#include "utils_cxx.hpp"

std::ostream & operator<<(std::ostream & os, cofactoring_strategy const & s)
{
    for (auto const & step: s.steps) {
        auto const & p = step.method.params;
        os << p.method << ' ' << p.parameterization << ' ' << p.B1 << ' '
           << p.B2 << ' ' << step.side << '\n';
    }
    os << fmt::format("Probability: {:.10f}\n", s.proba);
    os << fmt::format("Time: {:f}\n", s.time);
    return os;
}

std::istream & operator>>(std::istream & is, cofactoring_strategy & s)
{
    cofactoring_strategy r;

    for (;;) {
        is >> std::ws;
        if (!is.good())
            return is;
        if (!isdigit(is.peek()))
            break;
        unsigned long m[4];
        for (auto & x: m)
            if (!(is >> x))
                return is;
        int side;
        if (!(is >> side))
            return is;
        r.add(cofactoring_method::from_fields(m[0], m[1], m[2], m[3]), side);
    }

    if (!(is >> std::ws >> expect("Probability:") >> r.proba))
        return is;
    if (!(is >> std::ws >> expect("Time:") >> r.time))
        return is;

    s = std::move(r);
    return is;
}

std::ostream & operator<<(std::ostream & os,
                          cofactoring_strategy_list const & t)
{
    for (auto const & s: t)
        os << s;
    return os;
}

std::istream & operator>>(std::istream & is, cofactoring_strategy_list & t)
{
    for (;;) {
        is >> std::ws;
        if (is.eof())
            break;
        if (!is.good())
            return is;
        if (is.peek() == '#') {
            is.ignore(std::numeric_limits<std::streamsize>::max(), '\n');
            continue;
        }
        cofactoring_strategy s;
        if (!(is >> s))
            return is;
        t.push_back(std::move(s));
    }
    return is;
}
