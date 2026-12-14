"""Small helpers: TLS context from spiffe-helper files + SPIFFE ID check of the peer."""
import ssl, os
from cryptography import x509

def spiffe_id_of(der):
    cert = x509.load_der_x509_certificate(der)
    uris = cert.extensions.get_extension_for_class(x509.SubjectAlternativeName).value.get_values_for_type(
        x509.UniformResourceIdentifier)
    return uris[0] if uris else None

def cert_summary(pem_path):
    c = x509.load_pem_x509_certificate(open(pem_path, "rb").read())
    san = c.extensions.get_extension_for_class(x509.SubjectAlternativeName).value
    return dict(spiffe_id=san.get_values_for_type(x509.UniformResourceIdentifier)[0],
                serial=format(c.serial_number, "x")[:12], not_after=c.not_valid_after_utc.strftime("%H:%M:%S"))

def client_context(certdir):
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
    ctx.check_hostname = False          # SPIFFE: we check the URI SAN, not a DNS name
    ctx.verify_mode = ssl.CERT_REQUIRED
    ctx.load_verify_locations(os.path.join(certdir, "bundle.pem"))
    ctx.load_cert_chain(os.path.join(certdir, "svid.pem"), os.path.join(certdir, "svid_key.pem"))
    return ctx
